import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:path_provider/path_provider.dart';

// ══════════════════════════════════════════════════════════════════
// MLFrameService — Double-buffer + compute() Isolate
//
// POURQUOI LE STREAM FREEZAIT AVEC L'ANCIENNE APPROCHE :
//   captureFrame() était appelé, puis writeFile, puis MLKit, tous
//   séquentiellement dans le même microtask queue du thread UI.
//   Le RTCVideoView attendait la fin de cette chaîne pour repaint
//   → freeze visuel.
//
// SOLUTION — 3 principes :
//
//   1. DOUBLE BUFFER de fichiers tmp (frame_a.jpg / frame_b.jpg)
//      On écrit dans le fichier A pendant que MLKit lit le fichier B,
//      puis on alterne. MLKit ne lit jamais un fichier en cours
//      d'écriture → zéro conflit I/O.
//
//   2. Écriture fichier dans compute() Isolate
//      writeAsBytes est déchargé dans un Isolate via compute().
//      captureFrame() lui-même est async native — il passe par le
//      platform channel sans bloquer le thread Dart UI.
//      Le RTCVideoView utilise un pipeline OpenGL distinct → libre.
//
//   3. Guard _busy strict
//      Si MLKit analyse encore la frame précédente, on skip.
//      Pas de file d'attente → pas d'accumulation de latence.
// ══════════════════════════════════════════════════════════════════

typedef OnFrameReady = void Function(String tmpPath);

class MLFrameService {
  final MediaStream mediaStream;
  final OnFrameReady onFrame;
  final Duration interval;

  Timer? _timer;
  bool _busy = false;
  bool _running = false;

  // Double buffer — on alterne entre les deux fichiers
  String? _pathA;
  String? _pathB;
  bool _useA = true;

  // Compteur d'échecs consécutifs de captureFrame()
  int _failCount = 0;
  static const _maxFails = 5;

  MLFrameService({
    required this.mediaStream,
    required this.onFrame,
    this.interval = const Duration(milliseconds: 500),
  });

  // ── Démarrage ────────────────────────────────────────────────────

  Future<void> start() async {
    if (_running) return;
    _running = true;

    final dir = await getTemporaryDirectory();
    _pathA = '${dir.path}/ml_frame_a.jpg';
    _pathB = '${dir.path}/ml_frame_b.jpg';

    _timer = Timer.periodic(interval, (_) => _tick());
    debugPrint(
      '✅ MLFrameService démarré (double-buffer, ${interval.inMilliseconds}ms)',
    );
  }

  void stop() {
    _running = false;
    _timer?.cancel();
    _timer = null;
    _busy = false;
    _failCount = 0;
    debugPrint('🛑 MLFrameService arrêté');
  }

  void dispose() {
    stop();
    for (final p in [_pathA, _pathB]) {
      if (p != null) {
        try {
          File(p).deleteSync();
        } catch (_) {}
      }
    }
  }

  // ── Tick principal ────────────────────────────────────────────────

  Future<void> _tick() async {
    if (!_running || _busy) return;
    _busy = true;

    // Sélectionner le fichier de destination (double buffer)
    final writePath = _useA ? _pathA! : _pathB!;
    _useA = !_useA;

    try {
      final videoTracks = mediaStream.getVideoTracks();
      if (videoTracks.isEmpty) {
        debugPrint('⚠️ MLFrameService: aucun video track');
        return;
      }

      // 1. Capture async — passe par le platform channel natif,
      //    ne bloque pas le thread Dart UI ni le pipeline GL du renderer
      final Uint8List? frameBytes = await _captureFromTrack(videoTracks.first);

      if (frameBytes == null || frameBytes.isEmpty) {
        _failCount++;
        if (_failCount >= _maxFails) {
          debugPrint(
            '❌ MLFrameService: $_maxFails échecs consécutifs, pause 3s',
          );
          _timer?.cancel();
          await Future.delayed(const Duration(seconds: 3));
          if (_running) {
            _failCount = 0;
            _timer = Timer.periodic(interval, (_) => _tick());
          }
        }
        return;
      }

      _failCount = 0;

      // 2. Écriture dans un Isolate → non-bloquant pour le thread UI
      await compute(
        _writeFileIsolate,
        _WriteArgs(path: writePath, bytes: frameBytes),
      );

      // 3. Notifier GoLiveScreen — le fichier est prêt
      if (_running) onFrame(writePath);
    } catch (e) {
      debugPrint('⚠️ MLFrameService._tick: $e');
    } finally {
      _busy = false;
    }
  }

  // ── Capture + normalisation du type de retour ─────────────────────

  Future<Uint8List?> _captureFromTrack(MediaStreamTrack track) async {
    try {
      // ignore: avoid_dynamic_calls
      final dynamic raw = await track.captureFrame();
      if (raw == null) return null;
      if (raw is Uint8List) return raw;
      if (raw is ByteBuffer) return raw.asUint8List();
      // Wrapper .bytes (flutter_webrtc 0.11.x certains builds)
      try {
        // ignore: avoid_dynamic_calls
        final dynamic inner = raw.bytes;
        if (inner is Uint8List) return inner;
        if (inner is ByteBuffer) return inner.asUint8List();
      } catch (_) {}
      debugPrint('⚠️ captureFrame type inconnu: ${raw.runtimeType}');
      return null;
    } on MissingPluginException {
      debugPrint('❌ captureFrame: MissingPluginException — désactivation ML');
      stop();
      return null;
    } catch (e) {
      debugPrint('⚠️ captureFrame: $e');
      return null;
    }
  }
}

// ══════════════════════════════════════════════════════════════════
// Isolate helper — top-level requis par compute()
// ══════════════════════════════════════════════════════════════════

class _WriteArgs {
  final String path;
  final Uint8List bytes;
  const _WriteArgs({required this.path, required this.bytes});
}

Future<void> _writeFileIsolate(_WriteArgs args) async {
  await File(args.path).writeAsBytes(args.bytes, flush: true);
}
