import 'dart:async';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';

class ObjectDetectionResult {
  final List<DetectedObjectInfo> objects;
  final DateTime timestamp;
  final Size imageSize;

  const ObjectDetectionResult({
    required this.objects,
    required this.timestamp,
    required this.imageSize,
  });

  bool get hasObjects => objects.isNotEmpty;
  int get objectCount => objects.length;

  Map<String, List<DetectedObjectInfo>> get byCategory {
    final map = <String, List<DetectedObjectInfo>>{};
    for (final obj in objects) {
      final cat = obj.topLabel ?? 'Inconnu';
      map.putIfAbsent(cat, () => []).add(obj);
    }
    return map;
  }

  static ObjectDetectionResult get empty => ObjectDetectionResult(
    objects: [],
    timestamp: DateTime.now(),
    imageSize: Size.zero,
  );
}

class DetectedObjectInfo {
  final int? trackingId;
  final Rect boundingBox;
  final List<Label> labels;
  final String? topLabel;
  final double topConfidence;
  final Color displayColor;

  const DetectedObjectInfo({
    this.trackingId,
    required this.boundingBox,
    required this.labels,
    this.topLabel,
    required this.topConfidence,
    required this.displayColor,
  });

  bool get isTracked => trackingId != null;
}

class ObjectColors {
  static const _palette = [
    Color(0xFF7C3AED),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFF14B8A6),
  ];

  static Color forIndex(int index) => _palette[index % _palette.length];
  static Color forLabel(String label) => forIndex(label.hashCode.abs());
}

class ObjectDetectionMLService {
  ObjectDetector? _detector;
  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _isEnabled = true;

  Function(ObjectDetectionResult)? onResult;
  Function(String)? onError;

  DateTime _lastProcess = DateTime.fromMillisecondsSinceEpoch(0);
  static const _minInterval = Duration(milliseconds: 100);

  bool get isInitialized => _isInitialized;
  bool get isEnabled => _isEnabled;

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      final options = ObjectDetectorOptions(
        mode: DetectionMode.stream,
        classifyObjects: true,
        multipleObjects: true,
      );
      _detector = ObjectDetector(options: options);
      _isInitialized = true;
      debugPrint('✅ ObjectDetectionMLService: Initialized');
    } catch (e) {
      onError?.call('Erreur init ObjectDetection: $e');
      debugPrint('❌ ObjectDetectionMLService init error: $e');
    }
  }

  // ══════════════════════════════════════════════════════════════════
  // VERSION A : analyzeImageFile — lit un fichier JPEG capturé depuis
  // RTCVideoRenderer.getFrameImage() et écrit dans un fichier temporaire.
  // ══════════════════════════════════════════════════════════════════
  Future<void> analyzeImageFile(String imagePath) async {
    if (!_isInitialized || !_isEnabled || _isProcessing || _detector == null) {
      return;
    }

    final now = DateTime.now();
    if (now.difference(_lastProcess) < _minInterval) return;
    _lastProcess = now;
    _isProcessing = true;

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final detectedObjects = await _detector!.processImage(inputImage);

      // Taille standard HD pour les frames WebRTC
      const imageSize = Size(1280, 720);
      final objects = _buildObjectInfoList(detectedObjects);

      final result = ObjectDetectionResult(
        objects: objects,
        timestamp: DateTime.now(),
        imageSize: imageSize,
      );
      onResult?.call(result);
    } catch (e) {
      onError?.call('Erreur detection: $e');
      debugPrint('❌ ObjectDetectionMLService.analyzeImageFile: $e');
    } finally {
      _isProcessing = false;
    }
  }

  // Méthode legacy pour CameraImage (conservée pour compatibilité)
  Future<void> processFrame(CameraImage image, CameraDescription camera) async {
    if (!_isInitialized || !_isEnabled || _isProcessing || _detector == null) {
      return;
    }
    final now = DateTime.now();
    if (now.difference(_lastProcess) < _minInterval) return;
    _lastProcess = now;
    _isProcessing = true;

    try {
      final inputImage = _buildInputImage(image, camera);
      if (inputImage == null) {
        _isProcessing = false;
        return;
      }
      final detectedObjects = await _detector!.processImage(inputImage);
      final imageSize = Size(image.width.toDouble(), image.height.toDouble());
      final objects = _buildObjectInfoList(detectedObjects);
      final result = ObjectDetectionResult(
        objects: objects,
        timestamp: DateTime.now(),
        imageSize: imageSize,
      );
      onResult?.call(result);
    } catch (e) {
      onError?.call('Erreur detection: $e');
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _buildInputImage(CameraImage image, CameraDescription camera) {
    try {
      final sensorOrientation = camera.sensorOrientation;
      InputImageRotation rotation;

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        rotation =
            InputImageRotationValue.fromRawValue(sensorOrientation) ??
            InputImageRotation.rotation0deg;
      } else {
        rotation = switch (sensorOrientation) {
          90 => InputImageRotation.rotation90deg,
          180 => InputImageRotation.rotation180deg,
          270 => InputImageRotation.rotation270deg,
          _ => InputImageRotation.rotation0deg,
        };
      }

      final InputImageFormat format;
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        format = InputImageFormat.bgra8888;
      } else {
        format = InputImageFormat.nv21;
      }

      final WriteBuffer allBytes = WriteBuffer();
      for (final Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    } catch (e) {
      debugPrint('❌ ObjectDetectionMLService._buildInputImage: $e');
      return null;
    }
  }

  List<DetectedObjectInfo> _buildObjectInfoList(List<DetectedObject> raw) {
    return raw.map((obj) {
      final labels = obj.labels;
      final topLabel = labels.isNotEmpty
          ? _translateLabel(labels.first.text)
          : null;
      final topConf = labels.isNotEmpty ? labels.first.confidence : 0.0;
      final color = ObjectColors.forLabel(topLabel ?? 'default');
      return DetectedObjectInfo(
        trackingId: obj.trackingId,
        boundingBox: obj.boundingBox,
        labels: labels,
        topLabel: topLabel,
        topConfidence: topConf,
        displayColor: color,
      );
    }).toList();
  }

  String _translateLabel(String label) {
    const translations = {
      'Fashion good': 'Vêtement',
      'Food': 'Nourriture',
      'Home good': 'Objet ménager',
      'Place': 'Lieu',
      'Plant': 'Plante',
      'Animal': 'Animal',
      'Vehicle': 'Véhicule',
      'Person': 'Personne',
      'Electronic': 'Électronique',
      'Furniture': 'Meuble',
    };
    return translations[label] ?? label;
  }

  void toggleEnabled() => _isEnabled = !_isEnabled;
  void setEnabled(bool value) => _isEnabled = value;

  Future<void> dispose() async {
    onResult = null;
    onError = null;
    await _detector?.close();
    _detector = null;
    _isInitialized = false;
    debugPrint('🧹 ObjectDetectionMLService: Disposed');
  }
}

// ─── Overlay Widget ────────────────────────────────────────────────

class ObjectDetectionOverlay extends StatelessWidget {
  final ObjectDetectionResult? result;
  final Size previewSize;
  final bool showLabels;

  const ObjectDetectionOverlay({
    super.key,
    required this.result,
    required this.previewSize,
    this.showLabels = true,
  });

  @override
  Widget build(BuildContext context) {
    if (result == null || !result!.hasObjects) return const SizedBox.shrink();
    return CustomPaint(
      size: previewSize,
      painter: _ObjectBoxPainter(
        result: result!,
        previewSize: previewSize,
        showLabels: showLabels,
      ),
    );
  }
}

class _ObjectBoxPainter extends CustomPainter {
  final ObjectDetectionResult result;
  final Size previewSize;
  final bool showLabels;

  _ObjectBoxPainter({
    required this.result,
    required this.previewSize,
    required this.showLabels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (result.imageSize == Size.zero) return;
    final scaleX = size.width / result.imageSize.width;
    final scaleY = size.height / result.imageSize.height;

    for (final obj in result.objects) {
      final paint = Paint()
        ..color = obj.displayColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      final glowPaint = Paint()
        ..color = obj.displayColor.withOpacity(0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6;

      final rect = Rect.fromLTRB(
        obj.boundingBox.left * scaleX,
        obj.boundingBox.top * scaleY,
        obj.boundingBox.right * scaleX,
        obj.boundingBox.bottom * scaleY,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        glowPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        paint,
      );

      if (showLabels && obj.topLabel != null) {
        _drawLabel(canvas, obj, rect);
      }
    }
  }

  void _drawLabel(Canvas canvas, DetectedObjectInfo obj, Rect rect) {
    final label =
        '${obj.topLabel} ${(obj.topConfidence * 100).toStringAsFixed(0)}%';
    final trackStr = obj.isTracked ? ' #${obj.trackingId}' : '';
    final fullLabel = '$label$trackStr';

    final textSpan = TextSpan(
      text: fullLabel,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
    );

    final tp = TextPainter(text: textSpan, textDirection: ui.TextDirection.ltr)
      ..layout();
    const padding = 4.0;
    final bgRect = Rect.fromLTWH(
      rect.left,
      rect.top - tp.height - padding * 2,
      tp.width + padding * 2,
      tp.height + padding * 2,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(bgRect, const Radius.circular(6)),
      Paint()..color = obj.displayColor,
    );
    tp.paint(canvas, Offset(bgRect.left + padding, bgRect.top + padding));
  }

  @override
  bool shouldRepaint(_ObjectBoxPainter old) =>
      old.result != result || old.previewSize != previewSize;
}

// ─── HUD Widget ────────────────────────────────────────────────────

class ObjectCountHUD extends StatelessWidget {
  final ObjectDetectionResult? result;

  const ObjectCountHUD({super.key, this.result});

  @override
  Widget build(BuildContext context) {
    if (result == null || !result!.hasObjects) return const SizedBox.shrink();
    final byCategory = result!.byCategory;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.category_rounded,
            color: Color(0xFF7C3AED),
            size: 14,
          ),
          const SizedBox(width: 6),
          ...byCategory.entries
              .take(3)
              .map(
                (e) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    '${e.key} ×${e.value.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          if (byCategory.length > 3)
            Text(
              '+${byCategory.length - 3}',
              style: const TextStyle(color: Color(0xFFB0B0CC), fontSize: 11),
            ),
        ],
      ),
    );
  }
}
