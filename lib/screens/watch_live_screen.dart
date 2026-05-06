import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/live_stream_model.dart';
import '../services/webrtc_signaling_service.dart';
import '../store/app_store.dart';
import '../utils/theme.dart';

// ══════════════════════════════════════════════════════════════════
// WATCH LIVE SCREEN — Écran viewer WebRTC (v3 — VIDEO FIX)
//
// FIXES CRITIQUES :
//   ✅ RTCVideoRenderer initialisé AVANT joinAsViewer
//   ✅ srcObject assigné dans onRemoteStream → setState rebuild RTCVideoView
//   ✅ Pas de addTransceiver (cause principale de la vidéo invisible)
//   ✅ onTrack avec fallback stream manuel pour flutter_webrtc < 0.10
//   ✅ Wakelock, nettoyage Firebase, dispose complet
// ══════════════════════════════════════════════════════════════════

class WatchLiveScreen extends StatefulWidget {
  final LiveStream stream;

  const WatchLiveScreen({super.key, required this.stream});

  @override
  State<WatchLiveScreen> createState() => _WatchLiveScreenState();
}

class _WatchLiveScreenState extends State<WatchLiveScreen>
    with WidgetsBindingObserver {
  // ── WebRTC ───────────────────────────────────────────────────────
  final _remoteRenderer = RTCVideoRenderer();
  final _signaling = WebRTCSignalingService();

  // ── État ─────────────────────────────────────────────────────────
  bool _rendererReady = false;
  bool _streamReady = false;
  bool _isAudioMuted = false;
  RTCPeerConnectionState _connectionState =
      RTCPeerConnectionState.RTCPeerConnectionStateNew;

  // ── UI ────────────────────────────────────────────────────────────
  bool _showControls = true;
  bool _showChat = true;
  Timer? _controlsTimer;

  // ── Chat / viewers ────────────────────────────────────────────────
  final _chatCtrl = TextEditingController();
  final _chatScrollCtrl = ScrollController();
  List<ChatMessage> _messages = [];
  StreamSubscription<List<ChatMessage>>? _chatSub;
  StreamSubscription<int>? _viewerCountSub;
  int _viewerCount = 0;

  // ─── viewerId stable pour toute la session ────────────────────────
  late final String _viewerId;

  // ══════════════════════════════════════════════════════════════════
  // INIT
  // ══════════════════════════════════════════════════════════════════

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    // viewerId calculé une seule fois (pas de rebuild)
    final store = context.read<AppStore>();
    _viewerId =
        store.currentUser?.uid ??
        'anon_${DateTime.now().millisecondsSinceEpoch}';

    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // 1. Initialiser le renderer AVANT tout le reste
    await _remoteRenderer.initialize();
    if (!mounted) return;
    setState(() => _rendererReady = true);

    // 2. Configurer les callbacks signaling AVANT joinAsViewer
    _signaling.onRemoteStream = (MediaStream stream) {
      debugPrint('✅ WatchLiveScreen.onRemoteStream — vidéo reçue');
      if (!mounted) return;
      setState(() {
        // ✅ Assigner le stream au renderer déclenche le rendu vidéo
        _remoteRenderer.srcObject = stream;
        _streamReady = true;
      });
    };

    _signaling.onConnectionStateChange = (state) {
      if (!mounted) return;
      setState(() => _connectionState = state);
      debugPrint('🔗 WatchLive state: $state');
    };

    _signaling.onError = (msg) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    };

    // 3. Rejoindre le live WebRTC
    await _joinStream();

    // 4. Accessoires
    await WakelockPlus.enable();
    _initChat();
    _initViewerCount();
    _startControlsTimer();
  }

  Future<void> _joinStream() async {
    final store = context.read<AppStore>();
    try {
      if (store.currentUser != null) {
        await store.firestore.joinLive(
          widget.stream.id,
          store.currentUser!.uid,
        );
      }
      await _signaling.joinAsViewer(
        streamId: widget.stream.id,
        viewerId: _viewerId,
      );
      debugPrint('✅ joinAsViewer(${widget.stream.id}, $_viewerId)');
    } catch (e) {
      debugPrint('❌ _joinStream: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur connexion: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _initChat() {
    final store = context.read<AppStore>();
    _chatSub = store.firestore.getChatMessages(widget.stream.id).listen((msgs) {
      if (!mounted) return;
      setState(() => _messages = msgs);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_chatScrollCtrl.hasClients) {
          _chatScrollCtrl.animateTo(
            0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    });
  }

  void _initViewerCount() {
    final store = context.read<AppStore>();
    _viewerCountSub = store.firestore
        .getViewerCountStream(widget.stream.id)
        .listen((c) {
          if (mounted) setState(() => _viewerCount = c);
        });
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

  // ══════════════════════════════════════════════════════════════════
  // LIFECYCLE
  // ══════════════════════════════════════════════════════════════════

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controlsTimer?.cancel();
    _chatCtrl.dispose();
    _chatScrollCtrl.dispose();
    _chatSub?.cancel();
    _viewerCountSub?.cancel();

    // Quitter Firestore presence
    final store = context.read<AppStore>();
    final uid = store.currentUser?.uid;
    if (uid != null) {
      store.firestore.leaveLive(widget.stream.id, uid).catchError((_) {});
    }

    // ✅ Dispose renderer AVANT signaling (évite un crash sur srcObject)
    _remoteRenderer.srcObject = null;
    _remoteRenderer.dispose();
    _signaling.dispose();

    WakelockPlus.disable();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _signaling.setViewerAudioMuted(true);
    } else if (state == AppLifecycleState.resumed) {
      _signaling.setViewerAudioMuted(_isAudioMuted);
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // ACTIONS
  // ══════════════════════════════════════════════════════════════════

  void _toggleAudio() {
    setState(() => _isAudioMuted = !_isAudioMuted);
    _signaling.setViewerAudioMuted(_isAudioMuted);
  }

  void _sendMessage() {
    final text = _chatCtrl.text.trim();
    final store = context.read<AppStore>();
    if (text.isEmpty || store.currentUser == null) return;
    store.firestore.sendChatMessage(
      streamId: widget.stream.id,
      message: ChatMessage(
        id: '',
        userId: store.currentUser!.uid,
        username: store.currentUser!.username,
        message: text,
        timestamp: DateTime.now(),
        isStreamer: false,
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
            // ── 1. Vidéo ──────────────────────────────────────────
            _buildVideoLayer(),

            // ── 2. Chargement / erreur ────────────────────────────
            if (!_streamReady) _buildLoadingOverlay(),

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

            // ── 4. HUD supérieur ──────────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: AnimatedOpacity(
                  opacity: _showControls ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 300),
                  child: _buildTopHud(),
                ),
              ),
            ),

            // ── 5. Contrôles droite ───────────────────────────────
            Positioned(
              right: 16,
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

            // ── 6. Chat ───────────────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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

  // ── Couche vidéo ──────────────────────────────────────────────────

  Widget _buildVideoLayer() {
    // ✅ Le renderer doit être prêt ET avoir un srcObject pour afficher
    if (!_rendererReady) return const SizedBox.shrink();
    return RTCVideoView(
      _remoteRenderer,
      key: ValueKey(_streamReady),
      mirror: false,
      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  // ── Overlay chargement ────────────────────────────────────────────

  Widget _buildLoadingOverlay() {
    final isFailed =
        _connectionState ==
            RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
        _connectionState ==
            RTCPeerConnectionState.RTCPeerConnectionStateDisconnected;

    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isFailed)
              const Icon(
                Icons.signal_wifi_off,
                color: AppColors.error,
                size: 52,
              )
            else
              const SizedBox(
                width: 52,
                height: 52,
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 3,
                ),
              ),
            const SizedBox(height: 20),
            Text(
              isFailed ? 'Connexion perdue' : 'Connexion au live...',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.stream.title,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 13,
              ),
            ),
            if (isFailed) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () async {
                  setState(() {
                    _streamReady = false;
                    _connectionState =
                        RTCPeerConnectionState.RTCPeerConnectionStateNew;
                  });
                  await _signaling.dispose();
                  await _joinStream();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  // ── HUD supérieur ─────────────────────────────────────────────────

  Widget _buildTopHud() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Retour
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: const Text(
                        '● LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildConnectionDot(),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  widget.stream.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${widget.stream.streamerUsername} · 👁 $_viewerCount',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.65),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionDot() {
    final (color, label) = switch (_connectionState) {
      RTCPeerConnectionState.RTCPeerConnectionStateConnected => (
        AppColors.success,
        'Connecté',
      ),
      RTCPeerConnectionState.RTCPeerConnectionStateConnecting => (
        AppColors.warning,
        'Connexion...',
      ),
      RTCPeerConnectionState.RTCPeerConnectionStateFailed => (
        AppColors.error,
        'Échec',
      ),
      RTCPeerConnectionState.RTCPeerConnectionStateDisconnected => (
        AppColors.error,
        'Déconnecté',
      ),
      _ => (const Color(0xFF6B7280), 'En attente'),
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

  // ── Contrôles latéraux ────────────────────────────────────────────

  Widget _buildSideControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sideBtn(
          icon: _isAudioMuted ? Icons.volume_off : Icons.volume_up,
          label: _isAudioMuted ? 'Muet' : 'Son',
          onTap: _toggleAudio,
          color: _isAudioMuted ? AppColors.error : Colors.white,
          isActive: _isAudioMuted,
        ),
        const SizedBox(height: 16),
        _sideBtn(
          icon: _showChat ? Icons.chat_bubble : Icons.chat_bubble_outline,
          label: 'Chat',
          onTap: () => setState(() => _showChat = !_showChat),
          color: _showChat ? AppColors.primary : Colors.white,
          isActive: _showChat,
        ),
        const SizedBox(height: 16),
        _sideBtn(
          icon: Icons.fullscreen,
          label: 'Écran',
          onTap: () =>
              SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive),
          color: Colors.white,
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

  // ── Chat ──────────────────────────────────────────────────────────

  Widget _buildChatMessages() {
    if (_messages.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 160,
      child: ListView.builder(
        controller: _chatScrollCtrl,
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        itemCount: _messages.length,
        itemBuilder: (_, i) {
          final msg = _messages[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (msg.isStreamer)
                  Container(
                    margin: const EdgeInsets.only(right: 4, top: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Live',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                Text(
                  '${msg.username}: ',
                  style: TextStyle(
                    color: msg.isStreamer
                        ? AppColors.primary
                        : const Color(0xFFEC4899),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    shadows: const [Shadow(blurRadius: 3, color: Colors.black)],
                  ),
                ),
                Expanded(
                  child: Text(
                    msg.message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      shadows: [Shadow(blurRadius: 3, color: Colors.black)],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildChatInput() {
    final store = context.watch<AppStore>();
    if (!store.isLoggedIn) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Connectez-vous pour envoyer un message',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 12,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _chatCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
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
                fillColor: Colors.white.withOpacity(0.12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _sendMessage,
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
    );
  }
}
