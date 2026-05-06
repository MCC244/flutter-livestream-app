import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// ─── WebRTCSignalingService v5 — Filter Sync + Emoji Reactions ───
///
/// NOUVEAUTÉS v5 :
///
///   FEATURE 1 — Synchronisation du filtre actif (streamer → viewers)
///   ─────────────────────────────────────────────────────────────────
///   Le streamer publie son filtre dans :
///     live_signals/{streamId}/meta/activeFilter  (string : id du filtre)
///   Les viewers écoutent ce nœud et reçoivent le changement en temps réel
///   via le callback onFilterChanged(String filterId).
///
///   FEATURE 2 — Réactions emoji (viewers → streamer)
///   ──────────────────────────────────────────────────
///   Les viewers publient leurs réactions dans :
///     live_signals/{streamId}/reactions/{pushId}
///       { emoji, username, timestamp }
///   Le streamer écoute ce nœud via onReactionReceived(String emoji, String username).
///   Les réactions sont purgées automatiquement (limitToLast 50).
///
///   FIXES conservés depuis v4 (FIX 1-6 inchangés).

class WebRTCSignalingService {
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;

  static const Map<String, dynamic> _iceConfig = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun2.l.google.com:19302'},
      {'urls': 'stun:stun3.l.google.com:19302'},
      {'urls': 'stun:stun4.l.google.com:19302'},
    ],
    'sdpSemantics': 'unified-plan',
    'iceCandidatePoolSize': 10,
    'bundlePolicy': 'max-bundle',
    'rtcpMuxPolicy': 'require',
  };

  // ─── Streamer state ──────────────────────────────────────────────
  MediaStream? _localStream;
  String? _streamId;
  bool _frontCamera = true;
  bool _streamerStarted = false;

  final Map<String, RTCPeerConnection> _viewerConnections = {};
  final Map<String, StreamSubscription> _viewerIceSubscriptions = {};
  final Map<String, List<RTCIceCandidate>> _viewerPendingIce = {};
  final Map<String, bool> _viewerRemoteDescSet = {};
  final Set<String> _handledViewers = {};

  StreamSubscription? _newViewerChildAddedSub;
  StreamSubscription? _newViewerChildChangedSub;

  // ─── Viewer state ────────────────────────────────────────────────
  RTCPeerConnection? _peerConnection;
  MediaStream? _remoteStream;
  final List<RTCIceCandidate> _pendingIceCandidates = [];
  bool _remoteDescSet = false;
  String? _currentViewerId;
  int _viewerSessionStartMs = 0;
  bool _viewerAudioMuted = false;

  StreamSubscription? _answerSubscription;
  StreamSubscription? _streamerIceSubscription;

  // ─── Filter sync subscriptions ──────────────────────────────────
  StreamSubscription? _filterSubscription; // viewer écoute le filtre
  StreamSubscription? _reactionSubscription; // streamer écoute les réactions

  // ─── Callbacks ───────────────────────────────────────────────────
  Function(MediaStream)? onLocalStream;
  Function(MediaStream)? onRemoteStream;
  Function(RTCPeerConnectionState)? onConnectionStateChange;
  Function(String)? onError;

  /// Appelé chez le viewer quand le streamer change de filtre.
  /// Paramètre : filterId (String) — correspond à LiveFilterType.id
  Function(String filterId)? onFilterChanged;

  /// Appelé chez le streamer quand un viewer envoie une réaction emoji.
  /// Paramètres : emoji (String), username (String)
  Function(String emoji, String username)? onReactionReceived;

  // ════════════════════════════════════════════════════════════════
  // STREAMER
  // ════════════════════════════════════════════════════════════════

  Future<MediaStream?> startAsStreamer({
    required String streamId,
    bool frontCamera = true,
    bool audioEnabled = true,
  }) async {
    if (_streamerStarted) return _localStream;
    _streamerStarted = true;
    _streamId = streamId;
    _frontCamera = frontCamera;

    try {
      _localStream = await _getUserMedia(
        frontCamera: frontCamera,
        audioEnabled: audioEnabled,
      );

      _listenForNewViewers(streamId);
      _listenForReactions(streamId); // ✅ Écouter les réactions viewers
      onLocalStream?.call(_localStream!);
      debugPrint('🎥 Streamer ready — streamId: $streamId');
      return _localStream;
    } catch (e) {
      onError?.call('Erreur caméra: $e');
      debugPrint('❌ startAsStreamer: $e');
      return null;
    }
  }

  /// ✅ FEATURE 1 — Publier le filtre actif vers tous les viewers
  /// Appelé par GoLiveScreen à chaque changement de filtre.
  Future<void> publishFilter(String filterId) async {
    if (_streamId == null) return;
    try {
      await _rtdb
          .ref('live_signals/$_streamId/meta/activeFilter')
          .set(filterId);
      debugPrint('🎨 Filtre publié: $filterId');
    } catch (e) {
      debugPrint('⚠️ publishFilter: $e');
    }
  }

  /// ✅ FEATURE 2 — Écouter les réactions envoyées par les viewers
  void _listenForReactions(String streamId) {
    _reactionSubscription?.cancel();
    _reactionSubscription = _rtdb
        .ref('live_signals/$streamId/reactions')
        .limitToLast(50)
        .onChildAdded
        .listen((event) {
          final data = event.snapshot.value as Map<dynamic, dynamic>?;
          if (data == null) return;
          final emoji = data['emoji'] as String? ?? '❤️';
          final username = data['username'] as String? ?? 'anonyme';
          onReactionReceived?.call(emoji, username);
          debugPrint('🎉 Réaction reçue: $emoji de $username');
        });
  }

  void _listenForNewViewers(String streamId) {
    final viewersRef = _rtdb.ref('live_signals/$streamId/viewers');
    _newViewerChildAddedSub?.cancel();
    _newViewerChildChangedSub?.cancel();

    _newViewerChildAddedSub = viewersRef.onChildAdded.listen((event) async {
      final viewerId = event.snapshot.key;
      if (viewerId == null || _handledViewers.contains(viewerId)) return;
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      final offerData = data?['offer'] as Map<dynamic, dynamic>?;
      if (offerData != null) {
        _handledViewers.add(viewerId);
        await _handleNewViewer(streamId, viewerId, offerData);
      }
    });

    _newViewerChildChangedSub = viewersRef.onChildChanged.listen((event) async {
      final viewerId = event.snapshot.key;
      if (viewerId == null || _handledViewers.contains(viewerId)) return;
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      final offerData = data?['offer'] as Map<dynamic, dynamic>?;
      if (offerData != null) {
        _handledViewers.add(viewerId);
        await _handleNewViewer(streamId, viewerId, offerData);
      }
    });
  }

  Future<void> _handleNewViewer(
    String streamId,
    String viewerId,
    Map<dynamic, dynamic> offerData,
  ) async {
    debugPrint('📺 Nouveau viewer: $viewerId');
    try {
      final pc = await _createPeerConnection();
      _viewerConnections[viewerId] = pc;
      _viewerPendingIce[viewerId] = [];
      _viewerRemoteDescSet[viewerId] = false;

      pc.onConnectionState = (state) {
        debugPrint('🔗 Viewer $viewerId → $state');
        onConnectionStateChange?.call(state);
        if (state ==
                RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          _cleanupViewerConnection(viewerId, streamId: streamId);
        }
      };

      if (_localStream != null) {
        for (final track in _localStream!.getTracks()) {
          await pc.addTrack(track, _localStream!);
          debugPrint('  ↳ addTrack: ${track.kind} pour $viewerId');
        }
      }

      pc.onIceCandidate = (c) {
        if (c.candidate?.isNotEmpty ?? false) {
          _rtdb
              .ref('live_signals/$streamId/viewers/$viewerId/streamer_ice')
              .push()
              .set({
                'candidate': c.candidate,
                'sdpMid': c.sdpMid,
                'sdpMLineIndex': c.sdpMLineIndex,
                'timestamp': ServerValue.timestamp,
              });
        }
      };

      _listenForViewerIce(streamId, viewerId, pc);

      await pc.setRemoteDescription(
        RTCSessionDescription(
          offerData['sdp'] as String,
          offerData['type'] as String,
        ),
      );

      _viewerRemoteDescSet[viewerId] = true;
      await _flushViewerPendingIce(viewerId, pc);

      final answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);

      await _rtdb.ref('live_signals/$streamId/viewers/$viewerId/answer').set({
        'sdp': answer.sdp,
        'type': answer.type,
        'timestamp': ServerValue.timestamp,
      });

      debugPrint('✅ Answer envoyée à $viewerId');
    } catch (e) {
      debugPrint('❌ _handleNewViewer $viewerId: $e');
      _handledViewers.remove(viewerId);
      _cleanupViewerConnection(viewerId);
    }
  }

  Future<void> _flushViewerPendingIce(
    String viewerId,
    RTCPeerConnection pc,
  ) async {
    final pending = List<RTCIceCandidate>.from(
      _viewerPendingIce[viewerId] ?? [],
    );
    _viewerPendingIce[viewerId]?.clear();
    if (pending.isEmpty) return;
    debugPrint('⏩ Flush ${pending.length} ICE pour $viewerId');
    for (final c in pending) {
      try {
        await pc.addCandidate(c);
      } catch (e) {
        debugPrint('  ↳ flush err: $e');
      }
    }
  }

  void _listenForViewerIce(
    String streamId,
    String viewerId,
    RTCPeerConnection pc,
  ) {
    final sub = _rtdb
        .ref('live_signals/$streamId/viewers/$viewerId/viewer_ice')
        .onChildAdded
        .listen((event) async {
          final data = event.snapshot.value as Map<dynamic, dynamic>?;
          if (data == null) return;
          final c = RTCIceCandidate(
            data['candidate'] as String? ?? '',
            data['sdpMid'] as String?,
            data['sdpMLineIndex'] as int?,
          );
          if (!(_viewerRemoteDescSet[viewerId] ?? false)) {
            _viewerPendingIce[viewerId] ??= [];
            _viewerPendingIce[viewerId]!.add(c);
          } else {
            try {
              await pc.addCandidate(c);
            } catch (e) {
              debugPrint('❌ ICE viewer $viewerId: $e');
            }
          }
        });
    _viewerIceSubscriptions[viewerId] = sub;
  }

  void _cleanupViewerConnection(String viewerId, {String? streamId}) {
    _viewerIceSubscriptions.remove(viewerId)?.cancel();
    _viewerPendingIce.remove(viewerId);
    _viewerRemoteDescSet.remove(viewerId);
    _viewerConnections.remove(viewerId)?.close();
    _handledViewers.remove(viewerId);
    if (streamId != null) {
      _rtdb
          .ref('live_signals/$streamId/viewers/$viewerId')
          .remove()
          .catchError((_) {});
    }
    debugPrint('🧹 Viewer cleanup: $viewerId');
  }

  // ─── Contrôles streamer ──────────────────────────────────────────

  Future<void> switchCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? [];
    if (tracks.isEmpty) return;
    try {
      await Helper.switchCamera(tracks.first);
      _frontCamera = !_frontCamera;
    } catch (e) {
      debugPrint('❌ switchCamera: $e');
    }
  }

  void toggleMute(bool muted) =>
      _localStream?.getAudioTracks().forEach((t) => t.enabled = !muted);

  void toggleCamera(bool enabled) =>
      _localStream?.getVideoTracks().forEach((t) => t.enabled = enabled);

  // ════════════════════════════════════════════════════════════════
  // VIEWER
  // ════════════════════════════════════════════════════════════════

  Future<void> joinAsViewer({
    required String streamId,
    required String viewerId,
    String username = 'anonyme',
  }) async {
    _streamId = streamId;
    _currentViewerId = viewerId;
    _remoteDescSet = false;
    _pendingIceCandidates.clear();
    _viewerSessionStartMs = DateTime.now().millisecondsSinceEpoch;
    _viewerAudioMuted = false;

    try {
      _peerConnection = await _createPeerConnection();

      _peerConnection!.onConnectionState = (state) {
        debugPrint('🔗 Viewer state: $state');
        onConnectionStateChange?.call(state);
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          onError?.call('Connexion échouée. Vérifiez votre réseau.');
        }
      };
      await _peerConnection!.addTransceiver(
        kind: RTCRtpMediaType.RTCRtpMediaTypeAudio,
        init: RTCRtpTransceiverInit(direction: TransceiverDirection.RecvOnly),
      );
      await _peerConnection!.addTransceiver(
        kind: RTCRtpMediaType.RTCRtpMediaTypeVideo,
        init: RTCRtpTransceiverInit(direction: TransceiverDirection.RecvOnly),
      );
      // ── onTrack robuste (FIX v4 conservé) ───────────────────────
      MediaStream? builtStream;
      bool videoReceived = false;
      Timer? notifyTimer;

      _peerConnection!.onTrack = (RTCTrackEvent event) async {
        debugPrint(
          '📺 onTrack: kind=${event.track.kind} '
          'streams=${event.streams.length} '
          'enabled=${event.track.enabled}',
        );

        event.track.enabled = true;

        if (event.streams.isNotEmpty) {
          _remoteStream = event.streams.first;

          if (event.track.kind == 'audio') {
            event.track.enabled = !_viewerAudioMuted;
          }

          if (event.track.kind == 'video') {
            videoReceived = true;
            notifyTimer?.cancel();
            onRemoteStream?.call(_remoteStream!);
            debugPrint('✅ onRemoteStream appelé (event.streams, vidéo)');
          } else if (!videoReceived) {
            notifyTimer?.cancel();
            notifyTimer = Timer(const Duration(milliseconds: 1500), () {
              if (_remoteStream != null) {
                onRemoteStream?.call(_remoteStream!);
                debugPrint('✅ onRemoteStream (timeout, audio only)');
              }
            });
          }
          return;
        }

        // Fallback : construction manuelle
        builtStream ??= await createLocalMediaStream('remote_$viewerId');
        await builtStream!.addTrack(event.track);

        if (event.track.kind == 'audio') {
          event.track.enabled = !_viewerAudioMuted;
        }

        if (event.track.kind == 'video') {
          videoReceived = true;
          notifyTimer?.cancel();
          _remoteStream = builtStream;
          onRemoteStream?.call(_remoteStream!);
          debugPrint('✅ onRemoteStream (stream manuel, vidéo reçue)');
        } else if (!videoReceived) {
          notifyTimer?.cancel();
          notifyTimer = Timer(const Duration(milliseconds: 1500), () {
            if (builtStream != null && _remoteStream == null) {
              _remoteStream = builtStream;
              onRemoteStream?.call(_remoteStream!);
              debugPrint('✅ onRemoteStream (timeout, audio only)');
            }
          });
        }
      };

      _peerConnection!.onIceCandidate = (c) {
        if (c.candidate?.isNotEmpty ?? false) {
          _rtdb
              .ref('live_signals/$streamId/viewers/$viewerId/viewer_ice')
              .push()
              .set({
                'candidate': c.candidate,
                'sdpMid': c.sdpMid,
                'sdpMLineIndex': c.sdpMLineIndex,
                'timestamp': ServerValue.timestamp,
              });
        }
      };

      final offer = await _peerConnection!.createOffer();
      await _peerConnection!.setLocalDescription(offer);

      await _rtdb.ref('live_signals/$streamId/viewers/$viewerId/offer').set({
        'sdp': offer.sdp,
        'type': offer.type,
        'timestamp': ServerValue.timestamp,
      });

      debugPrint('📤 Offer publiée par viewer $viewerId');

      _listenForStreamerAnswer(streamId, viewerId);
      _listenForStreamerIce(streamId, viewerId);

      // ✅ FEATURE 1 — Écouter le filtre actif du streamer
      _listenForActiveFilter(streamId);
    } catch (e) {
      onError?.call('Erreur connexion: $e');
      debugPrint('❌ joinAsViewer: $e');
    }
  }

  /// ✅ FEATURE 1 — Viewer écoute le filtre du streamer en temps réel
  void _listenForActiveFilter(String streamId) {
    _filterSubscription?.cancel();
    _filterSubscription = _rtdb
        .ref('live_signals/$streamId/meta/activeFilter')
        .onValue
        .listen((event) {
          final filterId = event.snapshot.value as String?;
          if (filterId != null) {
            onFilterChanged?.call(filterId);
            debugPrint('🎨 Filtre reçu du streamer: $filterId');
          }
        });
  }

  /// ✅ FEATURE 2 — Viewer envoie une réaction emoji
  Future<void> sendReaction({
    required String emoji,
    required String username,
  }) async {
    if (_streamId == null) return;
    try {
      await _rtdb.ref('live_signals/$_streamId/reactions').push().set({
        'emoji': emoji,
        'username': username,
        'timestamp': ServerValue.timestamp,
      });
      debugPrint('✅ Réaction envoyée: $emoji');
    } catch (e) {
      debugPrint('⚠️ sendReaction: $e');
    }
  }

  void _listenForStreamerAnswer(String streamId, String viewerId) {
    _answerSubscription?.cancel();
    _answerSubscription = _rtdb
        .ref('live_signals/$streamId/viewers/$viewerId/answer')
        .onValue
        .listen((event) async {
          if (_remoteDescSet) return;
          final data = event.snapshot.value as Map<dynamic, dynamic>?;
          if (data == null || _peerConnection == null) return;
          try {
            await _peerConnection!.setRemoteDescription(
              RTCSessionDescription(
                data['sdp'] as String,
                data['type'] as String,
              ),
            );
            _remoteDescSet = true;
            debugPrint('✅ Answer appliquée');
            for (final c in List.of(_pendingIceCandidates)) {
              try {
                await _peerConnection!.addCandidate(c);
              } catch (_) {}
            }
            _pendingIceCandidates.clear();
          } catch (e) {
            debugPrint('❌ setRemoteDescription(answer): $e');
          }
        });
  }

  void _listenForStreamerIce(String streamId, String viewerId) {
    _streamerIceSubscription?.cancel();
    _streamerIceSubscription = _rtdb
        .ref('live_signals/$streamId/viewers/$viewerId/streamer_ice')
        .onChildAdded
        .listen((event) async {
          final data = event.snapshot.value as Map<dynamic, dynamic>?;
          if (data == null || _peerConnection == null) return;
          final ts = data['timestamp'] as int?;
          if (ts != null && ts < _viewerSessionStartMs) return;
          final c = RTCIceCandidate(
            data['candidate'] as String? ?? '',
            data['sdpMid'] as String?,
            data['sdpMLineIndex'] as int?,
          );
          if (!_remoteDescSet) {
            _pendingIceCandidates.add(c);
          } else {
            try {
              await _peerConnection!.addCandidate(c);
            } catch (e) {
              debugPrint('❌ ICE streamer: $e');
            }
          }
        });
  }

  void setViewerAudioMuted(bool muted) {
    _viewerAudioMuted = muted;
    _remoteStream?.getAudioTracks().forEach((t) {
      t.enabled = !muted;
      debugPrint('🔇 Audio track ${t.id} enabled: ${!muted}');
    });
  }

  // ════════════════════════════════════════════════════════════════
  // HELPERS
  // ════════════════════════════════════════════════════════════════

  Future<MediaStream> _getUserMedia({
    required bool frontCamera,
    required bool audioEnabled,
  }) => navigator.mediaDevices.getUserMedia({
    'audio': audioEnabled
        ? {
            'echoCancellation': true,
            'noiseSuppression': true,
            'autoGainControl': true,
          }
        : false,
    'video': {
      'facingMode': frontCamera ? 'user' : 'environment',
      'width': {'ideal': 1280, 'max': 1920},
      'height': {'ideal': 720, 'max': 1080},
      'frameRate': {'ideal': 30, 'max': 30},
    },
  });

  Future<RTCPeerConnection> _createPeerConnection() async {
    final pc = await createPeerConnection(_iceConfig);
    pc.onIceConnectionState = (s) => debugPrint('🧊 ICE: $s');
    pc.onSignalingState = (s) => debugPrint('📡 Signaling: $s');
    return pc;
  }

  // ════════════════════════════════════════════════════════════════
  // DISPOSE
  // ════════════════════════════════════════════════════════════════

  Future<void> dispose({bool cleanFirebase = false}) async {
    _newViewerChildAddedSub?.cancel();
    _newViewerChildChangedSub?.cancel();
    _answerSubscription?.cancel();
    _streamerIceSubscription?.cancel();
    _filterSubscription?.cancel();
    _reactionSubscription?.cancel();

    for (final s in _viewerIceSubscriptions.values) {
      s.cancel();
    }
    _viewerIceSubscriptions.clear();
    _viewerPendingIce.clear();
    _viewerRemoteDescSet.clear();

    for (final pc in _viewerConnections.values) {
      pc.close();
    }
    _viewerConnections.clear();
    _handledViewers.clear();

    _peerConnection?.close();
    _peerConnection = null;

    if (_localStream != null) {
      for (final t in _localStream!.getTracks()) {
        t.stop();
      }
      _localStream!.dispose();
      _localStream = null;
    }

    if (_remoteStream != null) {
      _remoteStream!.dispose();
      _remoteStream = null;
    }

    _pendingIceCandidates.clear();
    _remoteDescSet = false;

    if (cleanFirebase && _streamId != null) {
      _rtdb
          .ref('live_signals/$_streamId')
          .remove()
          .then((_) => debugPrint('🧹 Firebase signals supprimés: $_streamId'))
          .catchError((e) => debugPrint('⚠️ Firebase cleanup: $e'));
    } else if (_streamId != null && _currentViewerId != null) {
      _rtdb
          .ref('live_signals/$_streamId/viewers/$_currentViewerId')
          .remove()
          .catchError((_) {});
    }

    debugPrint('🧹 WebRTCSignalingService disposed');
  }

  MediaStream? get localStream => _localStream;
  MediaStream? get remoteStream => _remoteStream;
  int get activeViewerCount => _viewerConnections.length;
  bool get isConnected =>
      _peerConnection?.connectionState ==
      RTCPeerConnectionState.RTCPeerConnectionStateConnected;
}
