import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/live_stream_model.dart';
import '../services/webrtc_signaling_service.dart';
import '../services/Ml_face_detection_service.dart';
import '../services/Ml_text_recognition_service.dart';
import '../services/ml_object_detection_service.dart';
import '../services/ml_pose_detection_service.dart';
import '../services/live_stream_filters.dart';
import '../services/ml_frame_service.dart';
import '../store/app_store.dart';
import '../utils/theme.dart';
import 'login_screen.dart';

// ══════════════════════════════════════════════════════════════════
// GO LIVE SCREEN v5
//
// NOUVEAUTÉS :
//   ✅ Filtre actif publié vers tous les viewers via Firebase RTDB
//      → à chaque changement de filtre, publishFilter() est appelé
//   ✅ Réactions emoji des viewers affichées côté streamer
//      → onReactionReceived déclenche des bulles flottantes + compteur
//   ✅ Architecture ML conservée (MLFrameService double-buffer)
// ══════════════════════════════════════════════════════════════════

class GoLiveScreen extends StatefulWidget {
  const GoLiveScreen({super.key});
  @override
  State<GoLiveScreen> createState() => _GoLiveScreenState();
}

class _GoLiveScreenState extends State<GoLiveScreen>
    with WidgetsBindingObserver {
  // ── Controllers ──────────────────────────────────────────────────
  final _titleCtrl = TextEditingController();
  final _chatMsgCtrl = TextEditingController();
  final _localRenderer = RTCVideoRenderer();
  final _signaling = WebRTCSignalingService();

  // ── Preview camera ───────────────────────────────────────────────
  CameraController? _previewCameraCtrl;
  List<CameraDescription> _cameras = [];
  bool _previewCameraReady = false;

  // ── MLFrameService ───────────────────────────────────────────────
  MLFrameService? _mlFrameService;

  // ── ML Services ───────────────────────────────────────────────────
  final _faceML = FaceDetectionMLService();
  final _textML = TextRecognitionMLService();
  final _objectML = ObjectDetectionMLService();
  final _poseML = PoseDetectionMLService();

  // ── ValueNotifiers ────────────────────────────────────────────────
  final _faceResult = ValueNotifier<FaceAnalysisResult?>(null);
  final _textResult = ValueNotifier<TextRecognitionResult?>(null);
  final _objectResult = ValueNotifier<ObjectDetectionResult?>(null);
  final _poseResult = ValueNotifier<PoseDetectionResult?>(null);
  final _activeMLModel = ValueNotifier<int>(0);

  // ── État live ─────────────────────────────────────────────────────
  StreamCategory? _selectedCategory;
  LiveStream? _activeStream;
  bool _isStarting = false;
  bool _webRtcReady = false;
  bool _isMuted = false;
  bool _cameraOff = false;
  bool _frontCamera = true;
  bool _mlEnabled = true;
  bool _mlInitialized = false;
  bool _showMLOverlay = true;
  bool _showFilterBar = false;
  bool _mlCameraReady = false;
  LiveFilterType _activeFilter = LiveFilterType.none;
  Timer? _durationTimer;
  Duration _liveDuration = Duration.zero;
  Size _mlImageSize = const Size(1280, 720);

  RTCPeerConnectionState _connectionState =
      RTCPeerConnectionState.RTCPeerConnectionStateNew;

  // ── Réactions des viewers ─────────────────────────────────────────
  final List<_ViewerReaction> _viewerReactions = [];
  int _reactionKey = 0;
  int _totalReactionsCount = 0;

  static const _mlModels = [
    _MLModelInfo('Visage', '😊', AppColors.primary),
    _MLModelInfo('Texte', '📝', Color(0xFF06B6D4)),
    _MLModelInfo('Objets', '📦', Color(0xFF10B981)),
    _MLModelInfo('Posture', '🧍', Color(0xFFEC4899)),
  ];

  // ══════════════════════════════════════════════════════════════════
  // INIT
  // ══════════════════════════════════════════════════════════════════

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _localRenderer.initialize();
    _initEverything();
  }

  Future<void> _initEverything() async {
    await Future.wait([
      _faceML.initialize(),
      _textML.initialize(),
      _objectML.initialize(),
      _poseML.initialize(),
    ]);
    if (!mounted) return;

    _faceML.onResult = (r) => _faceResult.value = r;
    _faceML.onError = (e) => debugPrint('FaceML: $e');
    _textML.onResult = (r) => _textResult.value = r;
    _textML.onError = (e) => debugPrint('TextML: $e');
    _objectML.onResult = (r) => _objectResult.value = r;
    _objectML.onError = (e) => debugPrint('ObjectML: $e');
    _poseML.onResult = (r) => _poseResult.value = r;
    _poseML.onError = (e) => debugPrint('PoseML: $e');

    // ✅ FEATURE 2 — Réceptions des réactions viewers
    _signaling.onReactionReceived = (emoji, username) {
      if (!mounted) return;
      _spawnViewerReaction(emoji, username);
    };

    if (mounted) setState(() => _mlInitialized = true);
    await _initPreviewCamera();
  }

  // ══════════════════════════════════════════════════════════════════
  // RÉACTIONS VIEWERS
  // ══════════════════════════════════════════════════════════════════

  void _spawnViewerReaction(String emoji, String username) {
    final key = _reactionKey++;
    setState(() {
      _viewerReactions.add(
        _ViewerReaction(key: key, emoji: emoji, username: username),
      );
      _totalReactionsCount++;
    });
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) {
        setState(() => _viewerReactions.removeWhere((r) => r.key == key));
      }
    });
  }

  // ══════════════════════════════════════════════════════════════════
  // CAMÉRA PREVIEW
  // ══════════════════════════════════════════════════════════════════

  Future<void> _initPreviewCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;
      final cam = _cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras.first,
      );
      _previewCameraCtrl = CameraController(
        cam,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.iOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.nv21,
      );
      await _previewCameraCtrl!.initialize();
      if (mounted) setState(() => _previewCameraReady = true);
    } catch (e) {
      debugPrint('⚠️ Preview camera: $e');
    }
  }

  Future<void> _disposePreviewCamera() async {
    _previewCameraReady = false;
    try {
      await _previewCameraCtrl?.dispose();
    } catch (_) {}
    _previewCameraCtrl = null;
  }

  Future<void> _startMLFrameService() async {
    if (!_mlEnabled || !_mlInitialized) return;
    if (_mlFrameService != null) return;

    final stream = _signaling.localStream;
    if (stream == null) {
      debugPrint('⚠️ _startMLFrameService: localStream null, retry 500ms');
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted || _activeStream == null) return;
      return _startMLFrameService();
    }

    _mlFrameService = MLFrameService(
      mediaStream: stream,
      interval: const Duration(milliseconds: 500),
      onFrame: _dispatchMLFrame,
    );
    await _mlFrameService!.start();
    if (mounted) setState(() => _mlCameraReady = true);
    debugPrint('✅ MLFrameService démarré');
  }

  void _stopMLFrameService() {
    _mlFrameService?.stop();
    _mlFrameService?.dispose();
    _mlFrameService = null;
    if (mounted) setState(() => _mlCameraReady = false);
  }

  void _dispatchMLFrame(String tmpPath) {
    if (!_mlEnabled || _cameraOff || !mounted) return;
    switch (_activeMLModel.value) {
      case 0:
        _faceML.analyzeImageFile(tmpPath);
      case 1:
        _textML.analyzeImageFile(tmpPath);
      case 2:
        _objectML.analyzeImageFile(tmpPath);
      case 3:
        _poseML.analyzeImageFile(tmpPath);
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // LIFECYCLE
  // ══════════════════════════════════════════════════════════════════

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _titleCtrl.dispose();
    _chatMsgCtrl.dispose();
    _durationTimer?.cancel();
    _stopMLFrameService();
    _faceResult.dispose();
    _textResult.dispose();
    _objectResult.dispose();
    _poseResult.dispose();
    _activeMLModel.dispose();
    _disposePreviewCamera();
    _faceML.dispose();
    _textML.dispose();
    _objectML.dispose();
    _poseML.dispose();
    _localRenderer.dispose();
    WakelockPlus.disable();
    if (_activeStream != null) {
      _signaling.dispose(cleanFirebase: true);
    } else {
      _signaling.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _stopMLFrameService();
      if (_activeStream != null) _signaling.toggleCamera(false);
    } else if (state == AppLifecycleState.resumed) {
      if (_activeStream != null && !_cameraOff) _signaling.toggleCamera(true);
      if (_mlEnabled && _activeStream != null) _startMLFrameService();
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // ACTIONS LIVE
  // ══════════════════════════════════════════════════════════════════

  Future<void> _startLive() async {
    final store = context.read<AppStore>();
    if (store.currentUser == null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return;
    }
    if (_titleCtrl.text.trim().isEmpty) {
      _showSnack('Veuillez saisir un titre', isError: true);
      return;
    }
    if (_selectedCategory == null) {
      _showSnack('Veuillez choisir une catégorie', isError: true);
      return;
    }

    setState(() {
      _isStarting = true;
      _previewCameraReady = false;
    });

    try {
      await WakelockPlus.enable();
      SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

      await _disposePreviewCamera();
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;

      final stream = await store.firestore.startLiveStream(
        user: store.currentUser!,
        title: _titleCtrl.text.trim(),
        category: _selectedCategory!,
      );
      if (!mounted) return;

      _signaling.onConnectionStateChange = (s) {
        if (mounted) setState(() => _connectionState = s);
      };
      _signaling.onError = (e) => _showSnack(e, isError: true);
      _signaling.onLocalStream = (mediaStream) {
        if (mounted) {
          _localRenderer.srcObject = mediaStream;
          setState(() => _webRtcReady = true);
        }
      };

      // ✅ Écouter les réactions des viewers
      _signaling.onReactionReceived = (emoji, username) {
        if (!mounted) return;
        _spawnViewerReaction(emoji, username);
      };

      await _signaling.startAsStreamer(
        streamId: stream.id,
        frontCamera: _frontCamera,
        audioEnabled: true,
      );
      if (!mounted) return;

      // ✅ Publier le filtre initial
      await _signaling.publishFilter(_activeFilter.id);

      await store.firestore.joinLive(stream.id, store.currentUser!.uid);

      setState(() {
        _activeStream = stream;
        _isStarting = false;
      });

      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted)
          setState(() => _liveDuration += const Duration(seconds: 1));
      });

      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted || _activeStream == null) return;
      await _startMLFrameService();
    } catch (e) {
      if (mounted) {
        setState(() => _isStarting = false);
        _showSnack('Erreur: $e', isError: true);
        await _initPreviewCamera();
      }
    }
  }

  Future<void> _endLive() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A26),
        title: const Text(
          'Terminer le live ?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Voulez-vous arrêter la diffusion ?',
          style: TextStyle(color: Color(0xFFB0B0CC)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Continuer',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Terminer'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    _durationTimer?.cancel();
    final streamId = _activeStream!.id;
    final userId = context.read<AppStore>().currentUser?.uid;

    _stopMLFrameService();
    _clearMLResults();
    await _signaling.dispose(cleanFirebase: true);

    if (userId != null) {
      await context.read<AppStore>().firestore.leaveLive(streamId, userId);
    }
    await context.read<AppStore>().firestore.endLiveStream(streamId);
    WakelockPlus.disable();

    if (mounted) {
      setState(() {
        _activeStream = null;
        _webRtcReady = false;
        _mlCameraReady = false;
        _liveDuration = Duration.zero;
        _connectionState = RTCPeerConnectionState.RTCPeerConnectionStateNew;
        _viewerReactions.clear();
        _totalReactionsCount = 0;
      });
      await _initPreviewCamera();
    }
  }

  void _clearMLResults() {
    _faceResult.value = null;
    _textResult.value = null;
    _objectResult.value = null;
    _poseResult.value = null;
  }

  void _toggleMute() {
    setState(() => _isMuted = !_isMuted);
    _signaling.toggleMute(_isMuted);
  }

  void _toggleCamera() {
    setState(() => _cameraOff = !_cameraOff);
    _signaling.toggleCamera(!_cameraOff);
    if (_cameraOff) {
      _stopMLFrameService();
    } else if (_mlEnabled) {
      _startMLFrameService();
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    setState(() => _frontCamera = !_frontCamera);
    await _signaling.switchCamera();
  }

  Future<void> _toggleML() async {
    if (!_mlEnabled) {
      setState(() => _mlEnabled = true);
      await _startMLFrameService();
    } else {
      _stopMLFrameService();
      setState(() => _mlEnabled = false);
      _clearMLResults();
    }
  }

  void _switchMLModel(int index) {
    _activeMLModel.value = index;
    _clearMLResults();
  }

  /// ✅ FEATURE 1 — Changer le filtre ET le publier vers tous les viewers
  Future<void> _changeFilter(LiveFilterType filter) async {
    setState(() => _activeFilter = filter);
    if (_activeStream != null) {
      await _signaling.publishFilter(filter.id);
      debugPrint('🎨 Filtre publié: ${filter.id}');
    }
  }

  void _sendMessage(AppStore store) {
    final text = _chatMsgCtrl.text.trim();
    if (text.isEmpty || store.currentUser == null || _activeStream == null)
      return;
    store.firestore.sendChatMessage(
      streamId: _activeStream!.id,
      message: ChatMessage(
        id: '',
        userId: store.currentUser!.uid,
        username: store.currentUser!.username,
        message: text,
        timestamp: DateTime.now(),
        isStreamer: true,
      ),
    );
    _chatMsgCtrl.clear();
  }

  // ══════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    if (_activeStream != null) return _buildLiveScreen(store);
    return _buildSetupScreen(store);
  }

  // ── LIVE SCREEN ───────────────────────────────────────────────────

  Widget _buildLiveScreen(AppStore store) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Vidéo + filtre
          LiveFilterOverlay(filter: _activeFilter, child: _buildVideoLayer()),

          // 2. Camera off overlay
          if (_cameraOff) _buildCameraOffOverlay(),

          // 3. ML Overlays
          if (_mlEnabled && _showMLOverlay && _mlCameraReady)
            _MLOverlayLayer(
              faceResult: _faceResult,
              textResult: _textResult,
              objectResult: _objectResult,
              poseResult: _poseResult,
              activeModel: _activeMLModel,
              mlImageSize: _mlImageSize,
              frontCamera: _frontCamera,
            ),

          // 4. Gradient UI
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xBB000000),
                      Colors.transparent,
                      Color(0xCC000000),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.35, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // 5. HUD supérieur
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(child: _buildTopHud(store)),
          ),

          // 6. Panneaux ML
          if (_mlEnabled && _mlCameraReady)
            Positioned(
              top: 90,
              left: 12,
              child: _MLInfoPanels(
                faceResult: _faceResult,
                textResult: _textResult,
                objectResult: _objectResult,
                poseResult: _poseResult,
                activeModel: _activeMLModel,
              ),
            ),

          // 7. Badge filtre actif
          Positioned(
            top: 90,
            right: 12,
            child: FilterActiveBadge(filter: _activeFilter),
          ),

          // 8. ML loading badge
          if (_mlEnabled && !_mlCameraReady && _webRtcReady)
            Positioned(top: 90, left: 12, child: _MLLoadingBadge()),

          // 9. Contrôles caméra
          Positioned(right: 14, top: 140, child: _buildCameraControls()),

          // ✅ 10. Réactions viewers flottantes (côté streamer)
          ..._viewerReactions.map((r) => _buildViewerReactionWidget(r)),

          // ✅ 11. Compteur total de réactions
          if (_totalReactionsCount > 0)
            Positioned(
              top: 90,
              left: 0,
              right: 0,
              child: Center(child: _buildReactionCounter()),
            ),

          // 12. Barre filtres
          if (_showFilterBar)
            Positioned(
              bottom: 180,
              left: 0,
              right: 0,
              child: _buildFilterBar(),
            ),

          // 13. Chat
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: _ChatSection(
                key: ValueKey(_activeStream!.id),
                streamId: _activeStream!.id,
                store: store,
                chatCtrl: _chatMsgCtrl,
                onSend: () => _sendMessage(store),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ✅ FEATURE 2 — Widget d'une réaction viewer flottante (côté streamer)
  Widget _buildViewerReactionWidget(_ViewerReaction r) {
    return Positioned(
      left: 14,
      bottom: 220 + (_viewerReactions.indexOf(r) * 50.0),
      child:
          Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.15)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(r.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 6),
                    Text(
                      r.username,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
              .animate()
              .fadeIn(duration: 200.ms)
              .slideX(begin: -0.3, end: 0, duration: 300.ms)
              .then(delay: 2500.ms)
              .fadeOut(duration: 700.ms),
    );
  }

  Widget _buildReactionCounter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
          Text(
            '$_totalReactionsCount réaction${_totalReactionsCount > 1 ? 's' : ''}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoLayer() {
    final hasStream = _localRenderer.srcObject != null;
    if (!_webRtcReady && !hasStream) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 16),
              Text(
                'Initialisation caméra...',
                style: TextStyle(color: Colors.white54),
              ),
            ],
          ),
        ),
      );
    }
    if (!_webRtcReady && hasStream) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _webRtcReady = true);
      });
    }
    return RTCVideoView(
      _localRenderer,
      mirror: _frontCamera,
      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  Widget _buildCameraOffOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.85),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam_off,
              size: 60,
              color: Colors.white.withOpacity(0.5),
            ),
            const SizedBox(height: 12),
            Text(
              'Caméra désactivée',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHud(AppStore store) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '● LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatDuration(_liveDuration),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _buildConnectionBadge(),
                const SizedBox(height: 2),
                _ViewerCountBadge(
                  key: ValueKey(_activeStream!.id),
                  streamId: _activeStream!.id,
                  store: store,
                ),
              ],
            ),
          ),
          if (_mlEnabled) _buildMLModelSelector(),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _endLive,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.85),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Terminer',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMLModelSelector() {
    return ValueListenableBuilder<int>(
      valueListenable: _activeMLModel,
      builder: (_, active, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(_mlModels.length, (i) {
          final model = _mlModels[i];
          final isActive = active == i;
          return GestureDetector(
            onTap: () => _switchMLModel(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 3),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: isActive
                    ? model.color.withOpacity(0.9)
                    : Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isActive ? model.color : Colors.white.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Center(
                child: Text(model.emoji, style: const TextStyle(fontSize: 13)),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildConnectionBadge() {
    final (label, color) = switch (_connectionState) {
      RTCPeerConnectionState.RTCPeerConnectionStateConnected => (
        'Connecté',
        AppColors.success,
      ),
      RTCPeerConnectionState.RTCPeerConnectionStateConnecting => (
        'Connexion...',
        AppColors.warning,
      ),
      RTCPeerConnectionState.RTCPeerConnectionStateFailed => (
        'Échec',
        AppColors.error,
      ),
      RTCPeerConnectionState.RTCPeerConnectionStateDisconnected => (
        'Déconnecté',
        AppColors.error,
      ),
      _ => ('En attente', const Color(0xFF6B7280)),
    };
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildCameraControls() {
    return Column(
      children: [
        _ctrlBtn(
          icon: Icons.flip_camera_android,
          label: 'Flip',
          onTap: _switchCamera,
          color: Colors.white,
        ),
        const SizedBox(height: 12),
        _ctrlBtn(
          icon: _isMuted ? Icons.mic_off : Icons.mic,
          label: _isMuted ? 'Son off' : 'Son',
          onTap: _toggleMute,
          color: _isMuted ? AppColors.error : Colors.white,
          isActive: _isMuted,
        ),
        const SizedBox(height: 12),
        _ctrlBtn(
          icon: _cameraOff ? Icons.videocam_off : Icons.videocam,
          label: _cameraOff ? 'Cam off' : 'Cam',
          onTap: _toggleCamera,
          color: _cameraOff ? AppColors.error : Colors.white,
          isActive: _cameraOff,
        ),
        const SizedBox(height: 12),
        _ctrlBtn(
          icon: Icons.psychology,
          label: _mlEnabled ? 'ML ON' : 'ML OFF',
          onTap: _toggleML,
          color: _mlEnabled ? AppColors.primary : Colors.white54,
          isActive: _mlEnabled,
        ),
        const SizedBox(height: 12),
        _ctrlBtn(
          icon: Icons.auto_awesome,
          label: 'Filtres',
          onTap: () => setState(() => _showFilterBar = !_showFilterBar),
          color: _showFilterBar ? const Color(0xFFEC4899) : Colors.white,
          isActive: _showFilterBar,
        ),
        const SizedBox(height: 12),
        _ctrlBtn(
          icon: _showMLOverlay ? Icons.visibility : Icons.visibility_off,
          label: 'Overlay',
          onTap: () => setState(() => _showMLOverlay = !_showMLOverlay),
          color: _showMLOverlay ? AppColors.accent : Colors.white54,
        ),
      ],
    );
  }

  Widget _ctrlBtn({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isActive
                  ? color.withOpacity(0.2)
                  : Colors.black.withOpacity(0.5),
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive ? color : Colors.white.withOpacity(0.2),
              ),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 4),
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

  /// ✅ FEATURE 1 — Barre de filtres avec publication Firebase à chaque sélection
  Widget _buildFilterBar() {
    return Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.black.withOpacity(0.9),
                Colors.black.withOpacity(0.7),
              ],
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.1)),
            ),
          ),
          child: FilterSelectorBar(
            selectedFilter: _activeFilter,
            // ✅ _changeFilter publie le nouveau filtre vers les viewers
            onFilterChanged: _changeFilter,
          ),
        )
        .animate()
        .slideY(begin: 0.3, end: 0, duration: 300.ms, curve: Curves.easeOut)
        .fadeIn(duration: 200.ms);
  }

  // ── SETUP SCREEN ──────────────────────────────────────────────────

  Widget _buildSetupScreen(AppStore store) {
    final isDark = store.isDarkMode;
    return Scaffold(
      backgroundColor: AppColors.getBackground(isDark),
      appBar: AppBar(
        title: const Text('Démarrer un Live'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.getTextPrimary(isDark),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSetupPreviewCard(isDark)
                .animate()
                .fadeIn(delay: 100.ms)
                .scale(begin: const Offset(0.95, 0.95)),
            const SizedBox(height: AppSpacing.lg),

            Text(
              'Filtre Live',
              style: AppTypography.label(AppColors.getTextSecondary(isDark)),
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildSetupFilterSelector(isDark).animate().fadeIn(delay: 150.ms),
            const SizedBox(height: AppSpacing.xl),

            Text(
              'Titre du live *',
              style: AppTypography.label(AppColors.getTextSecondary(isDark)),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _titleCtrl,
              style: TextStyle(color: AppColors.getTextPrimary(isDark)),
              maxLength: 80,
              decoration: InputDecoration(
                hintText: 'Ex: Gaming ce soir 🎮',
                hintStyle: TextStyle(color: AppColors.getTextTertiary(isDark)),
                prefixIcon: Icon(
                  Icons.title,
                  color: AppColors.getTextTertiary(isDark),
                ),
              ),
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: AppSpacing.lg),

            Text(
              'Catégorie *',
              style: AppTypography.label(AppColors.getTextSecondary(isDark)),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: StreamCategory.values.map((c) {
                final selected = _selectedCategory == c;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : AppColors.getCard(isDark),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : AppColors.getBorder(isDark),
                      ),
                    ),
                    child: Text(
                      '${c.emoji} ${c.label}',
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : AppColors.getTextSecondary(isDark),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: AppSpacing.xxxl),

            if (_mlInitialized)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.success.withOpacity(0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: AppColors.success,
                      size: 14,
                    ),
                    SizedBox(width: 6),
                    Text(
                      '4 modèles ML prêts',
                      style: TextStyle(
                        color: AppColors.success,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

            SizedBox(
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppGradients.liveGradient,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.error.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isStarting ? null : _startLive,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                  ),
                  child: _isStarting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.fiber_manual_record,
                              color: Colors.white,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Démarrer le Live',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupPreviewCard(bool isDark) {
    return Container(
      height: 220,
      decoration: BoxDecoration(
        color: AppColors.getCard(isDark),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.getBorder(isDark)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Stack(
          fit: StackFit.expand,
          children: [
            LiveFilterOverlay(
              filter: _activeFilter,
              child: Container(
                color: AppColors.getCard(isDark),
                child:
                    (_previewCameraReady &&
                        _previewCameraCtrl != null &&
                        !_isStarting)
                    ? CameraPreview(_previewCameraCtrl!)
                    : Icon(
                        Icons.videocam,
                        size: 60,
                        color: AppColors.getTextTertiary(isDark),
                      ),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black.withOpacity(0.7), Colors.transparent],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ..._mlModels.map(
                      (m) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: m.color.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${m.emoji} ${m.name}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_activeFilter.emoji} ${_activeFilter.label}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSetupFilterSelector(bool isDark) {
    return SizedBox(
      height: 90,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: LiveFilterType.values.map((f) {
          final isSelected = _activeFilter == f;
          return GestureDetector(
            // ✅ Utiliser _changeFilter pour publier (même depuis le setup)
            onTap: () => _changeFilter(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              width: 62,
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        colors: f.gradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isSelected ? null : AppColors.getCard(isDark),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? f.gradientColors.first
                      : AppColors.getBorder(isDark),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: f.gradientColors.first.withOpacity(0.4),
                          blurRadius: 8,
                        ),
                      ]
                    : [],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(f.emoji, style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 4),
                  Text(
                    f.label,
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : AppColors.getTextSecondary(isDark),
                      fontSize: 9,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }
}

// ══════════════════════════════════════════════════════════════════
// Modèle réaction viewer
// ══════════════════════════════════════════════════════════════════

class _ViewerReaction {
  final int key;
  final String emoji;
  final String username;
  _ViewerReaction({
    required this.key,
    required this.emoji,
    required this.username,
  });
}

// ══════════════════════════════════════════════════════════════════
// Badge ML loading
// ══════════════════════════════════════════════════════════════════

class _MLLoadingBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.4)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
          SizedBox(width: 6),
          Text(
            'ML en attente...',
            style: TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

// ══════════════════════════════════════════════════════════════════
// Chat Section
// ══════════════════════════════════════════════════════════════════

class _ChatSection extends StatefulWidget {
  final String streamId;
  final AppStore store;
  final TextEditingController chatCtrl;
  final VoidCallback onSend;
  const _ChatSection({
    super.key,
    required this.streamId,
    required this.store,
    required this.chatCtrl,
    required this.onSend,
  });
  @override
  State<_ChatSection> createState() => _ChatSectionState();
}

class _ChatSectionState extends State<_ChatSection> {
  final _scrollCtrl = ScrollController();
  late StreamSubscription<List<ChatMessage>> _sub;
  List<ChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _sub = widget.store.firestore.getChatMessages(widget.streamId).listen((
      msgs,
    ) {
      if (mounted) setState(() => _messages = msgs);
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 180,
          child: _messages.isEmpty
              ? Center(
                  child: Text(
                    'Aucun message...',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 12,
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  itemCount: _messages.length,
                  itemBuilder: (_, i) {
                    final msg = _messages[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${msg.username}: ',
                            style: TextStyle(
                              color: msg.isStreamer
                                  ? AppColors.primary
                                  : const Color(0xFFEC4899),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              msg.message,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: widget.chatCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => widget.onSend(),
                  decoration: InputDecoration(
                    hintText: 'Envoyer un message...',
                    hintStyle: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 13,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: widget.onSend,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    gradient: AppGradients.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// Viewer Count Badge
// ══════════════════════════════════════════════════════════════════

class _ViewerCountBadge extends StatefulWidget {
  final String streamId;
  final AppStore store;
  const _ViewerCountBadge({
    super.key,
    required this.streamId,
    required this.store,
  });
  @override
  State<_ViewerCountBadge> createState() => _ViewerCountBadgeState();
}

class _ViewerCountBadgeState extends State<_ViewerCountBadge> {
  late StreamSubscription<int> _sub;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _sub = widget.store.firestore.getViewerCountStream(widget.streamId).listen((
      c,
    ) {
      if (mounted) setState(() => _count = c);
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      '👁 $_count spectateur${_count > 1 ? 's' : ''}',
      style: const TextStyle(color: Colors.white70, fontSize: 10),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// ML Overlay Layer
// ══════════════════════════════════════════════════════════════════

class _MLOverlayLayer extends StatelessWidget {
  final ValueNotifier<FaceAnalysisResult?> faceResult;
  final ValueNotifier<TextRecognitionResult?> textResult;
  final ValueNotifier<ObjectDetectionResult?> objectResult;
  final ValueNotifier<PoseDetectionResult?> poseResult;
  final ValueNotifier<int> activeModel;
  final Size mlImageSize;
  final bool frontCamera;

  const _MLOverlayLayer({
    required this.faceResult,
    required this.textResult,
    required this.objectResult,
    required this.poseResult,
    required this.activeModel,
    required this.mlImageSize,
    required this.frontCamera,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final previewSize = Size(constraints.maxWidth, constraints.maxHeight);
        return ValueListenableBuilder<int>(
          valueListenable: activeModel,
          builder: (_, model, __) => Stack(
            children: [
              if (model == 0)
                ValueListenableBuilder<FaceAnalysisResult?>(
                  valueListenable: faceResult,
                  builder: (_, r, __) => r == null
                      ? const SizedBox.shrink()
                      : FaceDetectionOverlayWidget(
                          result: r,
                          imageSize: mlImageSize,
                          widgetSize: previewSize,
                          isFrontCamera: frontCamera,
                        ),
                ),
              if (model == 1)
                ValueListenableBuilder<TextRecognitionResult?>(
                  valueListenable: textResult,
                  builder: (_, r, __) => r == null
                      ? const SizedBox.shrink()
                      : TextRecognitionOverlayWidget(
                          result: r,
                          imageSize: mlImageSize,
                          widgetSize: previewSize,
                          isFrontCamera: frontCamera,
                        ),
                ),
              if (model == 2)
                ValueListenableBuilder<ObjectDetectionResult?>(
                  valueListenable: objectResult,
                  builder: (_, r, __) => r == null
                      ? const SizedBox.shrink()
                      : ObjectDetectionOverlay(
                          result: r,
                          previewSize: previewSize,
                        ),
                ),
              if (model == 3)
                ValueListenableBuilder<PoseDetectionResult?>(
                  valueListenable: poseResult,
                  builder: (_, r, __) => r == null
                      ? const SizedBox.shrink()
                      : PoseSkeletonOverlay(
                          result: r,
                          previewSize: previewSize,
                        ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// ML Info Panels
// ══════════════════════════════════════════════════════════════════

class _MLInfoPanels extends StatelessWidget {
  final ValueNotifier<FaceAnalysisResult?> faceResult;
  final ValueNotifier<TextRecognitionResult?> textResult;
  final ValueNotifier<ObjectDetectionResult?> objectResult;
  final ValueNotifier<PoseDetectionResult?> poseResult;
  final ValueNotifier<int> activeModel;

  const _MLInfoPanels({
    required this.faceResult,
    required this.textResult,
    required this.objectResult,
    required this.poseResult,
    required this.activeModel,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: activeModel,
      builder: (_, model, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (model == 0)
            ValueListenableBuilder<FaceAnalysisResult?>(
              valueListenable: faceResult,
              builder: (_, r, __) => r == null
                  ? const SizedBox.shrink()
                  : FaceCoachingPanel(
                      result: r,
                    ).animate().fadeIn(duration: 300.ms),
            ),
          if (model == 1)
            ValueListenableBuilder<TextRecognitionResult?>(
              valueListenable: textResult,
              builder: (_, r, __) => (r == null || !r.hasText)
                  ? const SizedBox.shrink()
                  : _TextResultHUD(
                      result: r,
                    ).animate().fadeIn(duration: 300.ms),
            ),
          if (model == 2)
            ValueListenableBuilder<ObjectDetectionResult?>(
              valueListenable: objectResult,
              builder: (_, r, __) => r == null
                  ? const SizedBox.shrink()
                  : ObjectCountHUD(
                      result: r,
                    ).animate().fadeIn(duration: 300.ms),
            ),
          if (model == 3)
            ValueListenableBuilder<PoseDetectionResult?>(
              valueListenable: poseResult,
              builder: (_, r, __) => r == null
                  ? const SizedBox.shrink()
                  : PoseClassificationHUD(
                      result: r,
                    ).animate().fadeIn(duration: 300.ms),
            ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════
// Helpers
// ══════════════════════════════════════════════════════════════════

class _MLModelInfo {
  final String name;
  final String emoji;
  final Color color;
  const _MLModelInfo(this.name, this.emoji, this.color);
}

class _TextResultHUD extends StatelessWidget {
  final TextRecognitionResult result;
  const _TextResultHUD({required this.result});

  @override
  Widget build(BuildContext context) {
    final preview = result.fullText.length > 40
        ? '${result.fullText.substring(0, 40)}...'
        : result.fullText;
    return Container(
      constraints: const BoxConstraints(maxWidth: 180),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF06B6D4).withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.text_fields, color: Color(0xFF06B6D4), size: 12),
              const SizedBox(width: 4),
              Text(
                '${result.wordCount} mots',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            preview,
            style: const TextStyle(color: Colors.white, fontSize: 10),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
