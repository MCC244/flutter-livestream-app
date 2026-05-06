import 'dart:async';
import 'dart:math' as math;
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/live_stream_model.dart';
import '../services/webrtc_signaling_service.dart';
import '../services/live_stream_filters.dart';
import '../store/app_store.dart';
import '../utils/theme.dart';

// ══════════════════════════════════════════════════════════════════
// LIVE VIEWER SCREEN v5
//
// CORRECTIONS :
//   ✅ Vidéo WebRTC corrigée (renderer initialisé avant joinAsViewer,
//      srcObject assigné dans setState pour déclencher le repaint)
//   ✅ Filtre du streamer synchronisé en temps réel via Firebase RTDB
//      → le viewer voit immédiatement chaque changement de filtre
//   ✅ Réactions emoji envoyées au streamer via Firebase RTDB
//      → le streamer voit les réactions comme des messages flottants
//   ✅ LiveFilterOverlay appliqué sur la vidéo côté viewer
//   ✅ Reconnexion automatique améliorée
//   ✅ Wakelock + cleanup Firebase à la déconnexion
// ══════════════════════════════════════════════════════════════════

class LiveViewerScreen extends StatefulWidget {
  final LiveStream stream;
  const LiveViewerScreen({super.key, required this.stream});

  @override
  State<LiveViewerScreen> createState() => _LiveViewerScreenState();
}

class _LiveViewerScreenState extends State<LiveViewerScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  // ── WebRTC ───────────────────────────────────────────────────────
  final _remoteRenderer = RTCVideoRenderer();
  late final WebRTCSignalingService _signaling;

  // ── État général ─────────────────────────────────────────────────
  bool _rendererReady = false;
  bool _videoReady = false;
  bool _isMuted = false;
  bool _showChat = true;
  bool _showControls = true;
  bool _isConnecting = true;
  String? _connectionError;
  late String _viewerId;
  late AppStore _store;
  Timer? _controlsTimer;

  RTCPeerConnectionState _connState =
      RTCPeerConnectionState.RTCPeerConnectionStateNew;

  // ── Filtre synchronisé du streamer ───────────────────────────────
  LiveFilterType _activeFilter = LiveFilterType.none;

  // ── Réactions emoji ──────────────────────────────────────────────
  static const _reactions = ['❤️', '🔥', '😂', '👏', '😮', '💜', '🎉', '⚡'];
  final List<_FloatingEmoji> _floatingEmojis = [];
  int _emojiKey = 0;

  // ── Chat ──────────────────────────────────────────────────────────
  final _chatCtrl = TextEditingController();
  final _chatScrollCtrl = ScrollController();

  // ─── Animations ──────────────────────────────────────────────────
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    _store = context.read<AppStore>();
    _signaling = WebRTCSignalingService();

    _viewerId =
        _store.currentUser?.uid ??
        'guest_${DateTime.now().millisecondsSinceEpoch}';

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    // Rejoindre le compteur Firestore
    if (_store.currentUser != null) {
      _store.firestore.joinLive(widget.stream.id, _store.currentUser!.uid);
    }

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // 1. Initialiser le renderer AVANT tout le reste
    await _remoteRenderer.initialize();
    if (!mounted) return;
    setState(() => _rendererReady = true);

    // 2. Configurer les callbacks
    _signaling.onRemoteStream = (MediaStream stream) {
      debugPrint('✅ LiveViewerScreen.onRemoteStream reçu');
      if (!mounted) return;
      setState(() {
        // ✅ Assigner dans setState → déclenche le repaint de RTCVideoView
        _remoteRenderer.srcObject = stream;
        _videoReady = true;
        _isConnecting = false;
        _connectionError = null;
      });
    };

    _signaling.onConnectionStateChange = (state) {
      if (!mounted) return;
      setState(() => _connState = state);
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        setState(() {
          _connectionError = 'Connexion perdue.';
          _isConnecting = false;
          _videoReady = false;
        });
        // Reconnexion auto après 3s
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted && _connectionError != null) _reconnect();
        });
      }
    };

    _signaling.onError = (msg) {
      if (!mounted) return;
      setState(() {
        _connectionError = msg;
        _isConnecting = false;
      });
    };

    // ✅ FEATURE 1 — Réception du filtre streamer en temps réel
    _signaling.onFilterChanged = (filterId) {
      if (!mounted) return;
      final filter = LiveFilterType.values.firstWhere(
        (f) => f.id == filterId,
        orElse: () => LiveFilterType.none,
      );
      setState(() => _activeFilter = filter);
      debugPrint('🎨 Filtre appliqué côté viewer: ${filter.label}');
    };

    // 3. Rejoindre le live WebRTC
    await _connectToLive();

    // 4. Démarrer le timer de masquage des contrôles
    _startControlsTimer();
  }

  Future<void> _connectToLive() async {
    if (!mounted) return;
    setState(() {
      _isConnecting = true;
      _connectionError = null;
    });

    try {
      await _signaling.joinAsViewer(
        streamId: widget.stream.id,
        viewerId: _viewerId,
        username: _store.currentUser?.username ?? 'anonyme',
      );
      debugPrint('✅ joinAsViewer OK');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _connectionError = 'Erreur connexion: $e';
        _isConnecting = false;
      });
    }
  }

  Future<void> _reconnect() async {
    if (!mounted) return;
    setState(() {
      _videoReady = false;
      _isConnecting = true;
      _connectionError = null;
      _remoteRenderer.srcObject = null;
    });
    // Dispose l'ancienne connexion et en créer une nouvelle
    await _signaling.dispose();
    await _connectToLive();
  }

  void _startControlsTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _onTapScreen() {
    setState(() => _showControls = true);
    _startControlsTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controlsTimer?.cancel();
    _pulseCtrl.dispose();
    _chatCtrl.dispose();
    _chatScrollCtrl.dispose();

    // Quitter le compteur Firestore
    if (_store.currentUser != null) {
      _store.firestore
          .leaveLive(widget.stream.id, _store.currentUser!.uid)
          .catchError((_) {});
    }

    // ✅ Dispose renderer AVANT signaling
    _remoteRenderer.srcObject = null;
    _remoteRenderer.dispose();

    // Nettoyer Firebase
    _signaling.dispose().then((_) {
      FirebaseDatabase.instance
          .ref('live_signals/${widget.stream.id}/viewers/$_viewerId')
          .remove()
          .catchError((_) {});
    });

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _signaling.setViewerAudioMuted(true);
    } else if (state == AppLifecycleState.resumed) {
      _signaling.setViewerAudioMuted(_isMuted);
      // Si la vidéo s'est perdue en arrière-plan, reconnexion
      if (!_videoReady && mounted) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted && !_videoReady) _reconnect();
        });
      }
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // ACTIONS
  // ══════════════════════════════════════════════════════════════════

  void _toggleMute() {
    setState(() => _isMuted = !_isMuted);
    _signaling.setViewerAudioMuted(_isMuted);
  }

  /// ✅ FEATURE 2 — Envoyer une réaction emoji au streamer
  void _sendReaction(String emoji) {
    final username = _store.currentUser?.username ?? 'anonyme';

    // Envoyer via Firebase (visible par le streamer)
    _signaling.sendReaction(emoji: emoji, username: username);

    // Afficher localement en flottant
    _spawnFloatingEmoji(emoji);
  }

  void _spawnFloatingEmoji(String emoji) {
    final key = _emojiKey++;
    final dx = math.Random().nextDouble(); // position X aléatoire (0.0–1.0)
    setState(() {
      _floatingEmojis.add(_FloatingEmoji(key: key, emoji: emoji, dx: dx));
    });
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (mounted) {
        setState(() => _floatingEmojis.removeWhere((e) => e.key == key));
      }
    });
  }

  void _sendMessage() {
    final text = _chatCtrl.text.trim();
    if (text.isEmpty || _store.currentUser == null) return;
    final user = _store.currentUser!;
    _store.firestore.sendChatMessage(
      streamId: widget.stream.id,
      message: ChatMessage(
        id: '',
        userId: user.uid,
        username: user.username,
        avatarUrl: user.avatarUrl,
        message: text,
        timestamp: DateTime.now(),
        isStreamer: user.uid == widget.stream.streamerId,
      ),
    );
    _chatCtrl.clear();
  }

  // ══════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _onTapScreen,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── 1. Vidéo + filtre synchronisé ─────────────────────
            _buildVideoLayer(),

            // ── 2. Loading / Erreur ───────────────────────────────
            if (!_videoReady) _buildLoadingLayer(),

            // ── 3. Gradient haut/bas ──────────────────────────────
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xCC000000),
                        Colors.transparent,
                        Color(0xDD000000),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.4, 1.0],
                    ),
                  ),
                ),
              ),
            ),

            // ── 4. Badge filtre actif (si différent de none) ──────
            if (_activeFilter != LiveFilterType.none)
              Positioned(
                top: MediaQuery.of(context).padding.top + 64,
                left: 0,
                right: 0,
                child: Center(child: _FilterSyncBadge(filter: _activeFilter)),
              ),

            // ── 5. Emojis flottants ───────────────────────────────
            ..._floatingEmojis.map((e) => _buildFloatingEmoji(e)),

            // ── 6. Top bar (contrôles) ────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: AnimatedOpacity(
                  opacity: _showControls ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 300),
                  child: _buildTopBar(),
                ),
              ),
            ),

            // ── 7. Contrôles droite ───────────────────────────────
            Positioned(
              right: 14,
              top: 0,
              bottom: 0,
              child: AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: IgnorePointer(
                  ignoring: !_showControls,
                  child: Center(child: _buildSideControls()),
                ),
              ),
            ),

            // ── 8. Barre réactions + chat + input ─────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildReactionBar(),
                    const SizedBox(height: 6),
                    if (_showChat) _buildChatMessages(),
                    _buildChatInput(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── VIDEO LAYER ───────────────────────────────────────────────────

  Widget _buildVideoLayer() {
    if (!_rendererReady || !_videoReady) return const SizedBox.shrink();

    // ✅ LiveFilterOverlay appliqué avec le filtre synchronisé du streamer
    return LiveFilterOverlay(
      filter: _activeFilter,
      child: RTCVideoView(
        _remoteRenderer,
        key: ValueKey(_videoReady),
        mirror: false,
        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
      ),
    );
  }

  // ── LOADING / ERROR LAYER ─────────────────────────────────────────

  Widget _buildLoadingLayer() {
    if (_connectionError != null && !_isConnecting) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.signal_wifi_off,
                size: 56,
                color: Colors.white38,
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _connectionError!,
                  style: const TextStyle(color: Colors.white60, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _reconnect,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Chargement avec thumbnail en fond
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.stream.thumbnailUrl != null)
          CachedNetworkImage(
            imageUrl: widget.stream.thumbnailUrl!,
            fit: BoxFit.cover,
            color: Colors.black.withOpacity(0.6),
            colorBlendMode: BlendMode.darken,
          )
        else
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.4),
                  AppColors.secondary.withOpacity(0.3),
                  Colors.black,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => Transform.scale(
                  scale: 0.9 + 0.1 * _pulseCtrl.value,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withOpacity(
                        0.2 + 0.1 * _pulseCtrl.value,
                      ),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 3,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _isConnecting
                    ? 'Connexion au live...'
                    : 'En attente du streamer...',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.stream.streamerName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.stream.title,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── TOP BAR ───────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          // Retour
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 17,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Avatar
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withOpacity(0.3),
            backgroundImage: widget.stream.streamerAvatar != null
                ? CachedNetworkImageProvider(widget.stream.streamerAvatar!)
                : null,
            child: widget.stream.streamerAvatar == null
                ? Text(
                    widget.stream.streamerName.isNotEmpty
                        ? widget.stream.streamerName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 8),

          // Infos
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.stream.streamerName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  widget.stream.title,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Badge connexion
          _buildConnectionBadge(),
          const SizedBox(width: 6),

          // Compteur viewers
          StreamBuilder<int>(
            stream: _store.firestore.getViewerCountStream(widget.stream.id),
            builder: (_, snap) {
              final count = snap.data ?? widget.stream.viewerCount;
              return _ViewerBadge(count: count);
            },
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.3);
  }

  Widget _buildConnectionBadge() {
    final (label, color) = switch (_connState) {
      RTCPeerConnectionState.RTCPeerConnectionStateConnected => (
        'HD',
        AppColors.success,
      ),
      RTCPeerConnectionState.RTCPeerConnectionStateConnecting => (
        '...',
        AppColors.warning,
      ),
      RTCPeerConnectionState.RTCPeerConnectionStateFailed => (
        '✕',
        AppColors.error,
      ),
      _ => ('~', const Color(0xFF6B7280)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  // ── SIDE CONTROLS ─────────────────────────────────────────────────

  Widget _buildSideControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sideBtn(
          icon: _isMuted ? Icons.volume_off : Icons.volume_up,
          label: _isMuted ? 'Muet' : 'Son',
          onTap: _toggleMute,
          color: _isMuted ? AppColors.error : Colors.white,
          isActive: _isMuted,
        ),
        const SizedBox(height: 14),
        _sideBtn(
          icon: _showChat ? Icons.chat_bubble : Icons.chat_bubble_outline,
          label: 'Chat',
          onTap: () => setState(() => _showChat = !_showChat),
          color: _showChat ? AppColors.primary : Colors.white,
          isActive: _showChat,
        ),
      ],
    );
  }

  Widget _sideBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: () {
        onTap();
        _startControlsTimer();
      },
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isActive
                  ? color.withOpacity(0.2)
                  : Colors.black.withOpacity(0.5),
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive ? color : Colors.white.withOpacity(0.2),
              ),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── REACTION BAR ──────────────────────────────────────────────────

  Widget _buildReactionBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.65),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: _reactions.map((emoji) {
                return GestureDetector(
                  onTap: () => _sendReaction(emoji),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(emoji, style: const TextStyle(fontSize: 21)),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ── FLOATING EMOJIS ───────────────────────────────────────────────

  Widget _buildFloatingEmoji(_FloatingEmoji e) {
    return Positioned(
      right: 14 + e.dx * (MediaQuery.of(context).size.width * 0.6),
      bottom: 220,
      child: _FloatingEmojiWidget(emoji: e.emoji)
          .animate()
          .moveY(begin: 0, end: -200, duration: 2800.ms, curve: Curves.easeOut)
          .scaleXY(begin: 0.6, end: 1.1, duration: 300.ms)
          .fadeOut(delay: 2000.ms, duration: 800.ms),
    );
  }

  // ── CHAT ──────────────────────────────────────────────────────────

  Widget _buildChatMessages() {
    return SizedBox(
      height: 170,
      child: StreamBuilder<List<ChatMessage>>(
        stream: _store.firestore.getChatMessages(widget.stream.id),
        builder: (_, snap) {
          final msgs = snap.data ?? [];
          if (msgs.isEmpty) {
            return Center(
              child: Text(
                'Soyez le premier à écrire !',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.45),
                  fontSize: 12,
                ),
              ),
            );
          }
          return ListView.builder(
            controller: _chatScrollCtrl,
            reverse: true,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            itemCount: msgs.length,
            itemBuilder: (_, i) {
              final msg = msgs[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: AppColors.primary.withOpacity(0.35),
                      backgroundImage: msg.avatarUrl != null
                          ? CachedNetworkImageProvider(msg.avatarUrl!)
                          : null,
                      child: msg.avatarUrl == null
                          ? Text(
                              msg.username.isNotEmpty
                                  ? msg.username[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: msg.isStreamer
                              ? AppColors.primary.withOpacity(0.28)
                              : Colors.black.withOpacity(0.52),
                          borderRadius: BorderRadius.circular(10),
                          border: msg.isStreamer
                              ? Border.all(
                                  color: AppColors.primary.withOpacity(0.45),
                                )
                              : null,
                        ),
                        child: RichText(
                          text: TextSpan(
                            children: [
                              if (msg.isStreamer)
                                const TextSpan(
                                  text: '⭐ ',
                                  style: TextStyle(fontSize: 11),
                                ),
                              TextSpan(
                                text: '${msg.username}  ',
                                style: TextStyle(
                                  color: msg.isStreamer
                                      ? AppColors.primary
                                      : const Color(0xFFEC4899),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  shadows: const [
                                    Shadow(blurRadius: 3, color: Colors.black),
                                  ],
                                ),
                              ),
                              TextSpan(
                                text: msg.message,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  shadows: [
                                    Shadow(blurRadius: 3, color: Colors.black),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildChatInput() {
    final isGuest = _store.currentUser == null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _chatCtrl,
              enabled: !isGuest,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: InputDecoration(
                hintText: isGuest
                    ? 'Connectez-vous pour chatter'
                    : 'Envoyer un message...',
                hintStyle: TextStyle(
                  color: Colors.white.withOpacity(0.4),
                  fontSize: 12,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                filled: true,
                fillColor: Colors.black.withOpacity(0.55),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.18)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.18)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: isGuest ? null : _sendMessage,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: isGuest ? null : AppGradients.primaryGradient,
                color: isGuest ? Colors.grey.withOpacity(0.25) : null,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 17,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// Sub-widgets
// ══════════════════════════════════════════════════════════════════

class _ViewerBadge extends StatelessWidget {
  final int count;
  const _ViewerBadge({required this.count});

  String _fmt(int n) => n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}K' : '$n';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.6),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: AppColors.error.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.error,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            'LIVE',
            style: TextStyle(
              color: AppColors.error,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.visibility, size: 11, color: Colors.white60),
          const SizedBox(width: 3),
          Text(
            _fmt(count),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge affiché côté viewer pour indiquer le filtre actif du streamer
class _FilterSyncBadge extends StatelessWidget {
  final LiveFilterType filter;
  const _FilterSyncBadge({required this.filter});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: filter.gradientColors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: filter.gradientColors.first.withOpacity(0.4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(filter.emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
          Text(
            filter.label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.8, 0.8));
  }
}

/// Modèle pour un emoji flottant
class _FloatingEmoji {
  final int key;
  final String emoji;
  final double dx; // 0.0 à 1.0, position X relative
  _FloatingEmoji({required this.key, required this.emoji, required this.dx});
}

/// Widget pour un emoji flottant avec animation
class _FloatingEmojiWidget extends StatelessWidget {
  final String emoji;
  const _FloatingEmojiWidget({required this.emoji});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        shape: BoxShape.circle,
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 26)),
    );
  }
}
