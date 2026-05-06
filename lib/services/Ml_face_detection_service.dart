import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceAnalysisResult {
  final List<Face> faces;
  final FramingScore framingScore;
  final List<String> coachingMessages;
  final bool isSmiling;
  final bool eyesOpen;
  final FaceHeadPose? headPose;

  const FaceAnalysisResult({
    required this.faces,
    required this.framingScore,
    required this.coachingMessages,
    required this.isSmiling,
    required this.eyesOpen,
    this.headPose,
  });

  bool get hasFace => faces.isNotEmpty;
  Face? get primaryFace => faces.isEmpty ? null : faces.first;
}

class FramingScore {
  final double score;
  final FramingQuality quality;
  final String label;

  const FramingScore({
    required this.score,
    required this.quality,
    required this.label,
  });

  static const FramingScore unknown = FramingScore(
    score: 0,
    quality: FramingQuality.unknown,
    label: 'Analyse...',
  );

  Color get color {
    switch (quality) {
      case FramingQuality.excellent:
        return const Color(0xFF10B981);
      case FramingQuality.good:
        return const Color(0xFFF59E0B);
      case FramingQuality.poor:
        return const Color(0xFFEF4444);
      case FramingQuality.noFace:
        return const Color(0xFF6B7280);
      case FramingQuality.unknown:
        return const Color(0xFF6B7280);
    }
  }
}

enum FramingQuality { excellent, good, poor, noFace, unknown }

class FaceHeadPose {
  final double rotX;
  final double rotY;
  final double rotZ;

  const FaceHeadPose({
    required this.rotX,
    required this.rotY,
    required this.rotZ,
  });

  bool get isFacingCamera =>
      rotX.abs() < 15 && rotY.abs() < 20 && rotZ.abs() < 15;
}

class FaceDetectionMLService {
  late final FaceDetector _detector;
  bool _isInitialized = false;
  bool _isProcessing = false;
  DateTime _lastProcess = DateTime.fromMillisecondsSinceEpoch(0);
  static const _minInterval = Duration(milliseconds: 500);

  Function(FaceAnalysisResult)? onResult;
  Function(String)? onError;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        enableLandmarks: true,
        enableContours: true,
        enableClassification: true,
        enableTracking: true,
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.1,
      ),
    );
    _isInitialized = true;
    debugPrint('✅ FaceDetectionMLService: Initialized');
  }

  // ══════════════════════════════════════════════════════════════════
  // VERSION A : analyzeImageFile — lit un fichier JPEG capturé depuis
  // RTCVideoRenderer.getFrameImage() et écrit dans un fichier temporaire.
  //
  // C'est la méthode principale appelée pendant le live.
  // Throttle interne : si un traitement est déjà en cours, on ignore.
  // ══════════════════════════════════════════════════════════════════
  Future<void> analyzeImageFile(String imagePath) async {
    if (!_isInitialized || _isProcessing) return;

    final now = DateTime.now();
    if (now.difference(_lastProcess) < _minInterval) return;
    _lastProcess = now;
    _isProcessing = true;

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final faces = await _detector.processImage(inputImage);

      // On ne connaît pas la taille exacte de la frame WebRTC,
      // on utilise une taille standard HD (le rendu overlay s'adapte).
      final result = _analyze(faces, const Size(1280, 720));
      onResult?.call(result);
    } catch (e) {
      onError?.call('FaceDetection error: $e');
      debugPrint('❌ FaceDetectionMLService.analyzeImageFile: $e');
    } finally {
      _isProcessing = false;
    }
  }

  // Méthode legacy pour CameraImage (conservée pour compatibilité)
  Future<void> processFrame(
    CameraImage cameraImage,
    int sensorOrientation,
    bool isFrontCamera,
  ) async {
    if (!_isInitialized || _isProcessing) return;
    final now = DateTime.now();
    if (now.difference(_lastProcess) < _minInterval) return;
    _lastProcess = now;
    _isProcessing = true;

    try {
      final inputImage = _buildInputImage(
        cameraImage,
        sensorOrientation,
        isFrontCamera,
      );
      if (inputImage == null) {
        _isProcessing = false;
        return;
      }
      final faces = await _detector.processImage(inputImage);
      final result = _analyze(
        faces,
        Size(cameraImage.width.toDouble(), cameraImage.height.toDouble()),
      );
      onResult?.call(result);
    } catch (e) {
      onError?.call('FaceDetection error: $e');
      debugPrint('❌ FaceDetectionMLService: $e');
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _buildInputImage(
    CameraImage image,
    int sensorOrientation,
    bool isFrontCamera,
  ) {
    try {
      final rotation = _getInputImageRotation(sensorOrientation, isFrontCamera);
      if (rotation == null) return null;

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
      debugPrint('❌ FaceDetectionMLService._buildInputImage: $e');
      return null;
    }
  }

  InputImageRotation? _getInputImageRotation(
    int sensorOrientation,
    bool isFrontCamera,
  ) {
    switch (sensorOrientation) {
      case 0:
        return InputImageRotation.rotation0deg;
      case 90:
        return isFrontCamera
            ? InputImageRotation.rotation270deg
            : InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return isFrontCamera
            ? InputImageRotation.rotation90deg
            : InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  FaceAnalysisResult _analyze(List<Face> faces, Size imageSize) {
    if (faces.isEmpty) {
      return FaceAnalysisResult(
        faces: [],
        framingScore: const FramingScore(
          score: 0,
          quality: FramingQuality.noFace,
          label: 'Aucun visage détecté',
        ),
        coachingMessages: ['Placez votre visage dans le cadre'],
        isSmiling: false,
        eyesOpen: false,
      );
    }

    final face = faces.first;
    final box = face.boundingBox;

    final centerX = (box.left + box.width / 2) / imageSize.width;
    final centerY = (box.top + box.height / 2) / imageSize.height;
    final faceWidthRatio = box.width / imageSize.width;

    final hScore = 1.0 - ((centerX - 0.5).abs() * 2.5).clamp(0.0, 1.0);
    final idealY = 0.35;
    final vScore = 1.0 - ((centerY - idealY).abs() * 3.0).clamp(0.0, 1.0);

    double sizeScore;
    if (faceWidthRatio < 0.15) {
      sizeScore = faceWidthRatio / 0.15;
    } else if (faceWidthRatio <= 0.50) {
      sizeScore = 1.0;
    } else {
      sizeScore = 1.0 - ((faceWidthRatio - 0.50) * 3.0).clamp(0.0, 1.0);
    }

    final rotX = face.headEulerAngleX ?? 0;
    final rotY = face.headEulerAngleY ?? 0;
    final rotZ = face.headEulerAngleZ ?? 0;
    final angleScore =
        (1.0 - (rotX.abs() / 25 + rotY.abs() / 30 + rotZ.abs() / 20) / 3).clamp(
          0.0,
          1.0,
        );

    final totalScore =
        (hScore * 0.3 + vScore * 0.2 + sizeScore * 0.35 + angleScore * 0.15)
            .clamp(0.0, 1.0);

    FramingQuality quality;
    String label;
    if (totalScore >= 0.80) {
      quality = FramingQuality.excellent;
      label = 'Cadrage parfait ✨';
    } else if (totalScore >= 0.55) {
      quality = FramingQuality.good;
      label = 'Bon cadrage';
    } else {
      quality = FramingQuality.poor;
      label = 'Ajustez le cadrage';
    }

    final coaching = <String>[];
    if (faceWidthRatio < 0.15) {
      coaching.add('📏 Rapprochez-vous de la caméra');
    } else if (faceWidthRatio > 0.55) {
      coaching.add('📏 Éloignez-vous légèrement');
    }
    if (centerX < 0.35) {
      coaching.add('➡️ Déplacez-vous vers la droite');
    } else if (centerX > 0.65) {
      coaching.add('⬅️ Déplacez-vous vers la gauche');
    }
    if (centerY < 0.15) {
      coaching.add('⬇️ Baissez légèrement la caméra');
    } else if (centerY > 0.60) {
      coaching.add('⬆️ Levez la caméra');
    }
    if (rotY.abs() > 20) coaching.add('👀 Regardez droit vers la caméra');
    if (rotZ.abs() > 15) coaching.add('📐 Redressez légèrement la tête');
    if (coaching.isEmpty) coaching.add('🎯 Position idéale !');

    final smileProb = face.smilingProbability ?? 0;
    final leftEyeProb = face.leftEyeOpenProbability ?? 1;
    final rightEyeProb = face.rightEyeOpenProbability ?? 1;

    return FaceAnalysisResult(
      faces: faces,
      framingScore: FramingScore(
        score: totalScore,
        quality: quality,
        label: label,
      ),
      coachingMessages: coaching,
      isSmiling: smileProb > 0.7,
      eyesOpen: leftEyeProb > 0.5 && rightEyeProb > 0.5,
      headPose: FaceHeadPose(rotX: rotX, rotY: rotY, rotZ: rotZ),
    );
  }

  Future<void> dispose() async {
    onResult = null;
    onError = null;
    await _detector.close();
    _isInitialized = false;
    debugPrint('🧹 FaceDetectionMLService: Disposed');
  }
}

// ─── Overlay Widget ────────────────────────────────────────────────

class FaceDetectionOverlayWidget extends StatelessWidget {
  final FaceAnalysisResult? result;
  final Size imageSize;
  final Size widgetSize;
  final bool isFrontCamera;

  const FaceDetectionOverlayWidget({
    super.key,
    required this.result,
    required this.imageSize,
    required this.widgetSize,
    this.isFrontCamera = true,
  });

  @override
  Widget build(BuildContext context) {
    if (result == null || !result!.hasFace) return const SizedBox.shrink();
    return CustomPaint(
      size: widgetSize,
      painter: _FaceOverlayPainter(
        result: result!,
        imageSize: imageSize,
        widgetSize: widgetSize,
        isFrontCamera: isFrontCamera,
      ),
    );
  }
}

class _FaceOverlayPainter extends CustomPainter {
  final FaceAnalysisResult result;
  final Size imageSize;
  final Size widgetSize;
  final bool isFrontCamera;

  _FaceOverlayPainter({
    required this.result,
    required this.imageSize,
    required this.widgetSize,
    required this.isFrontCamera,
  });

  Offset _scale(double x, double y) {
    final scaleX = widgetSize.width / imageSize.width;
    final scaleY = widgetSize.height / imageSize.height;
    final sx = isFrontCamera ? widgetSize.width - x * scaleX : x * scaleX;
    return Offset(sx, y * scaleY);
  }

  Rect _scaleRect(Rect r) {
    final tl = _scale(r.left, r.top);
    final br = _scale(r.right, r.bottom);
    return Rect.fromLTRB(
      tl.dx.clamp(0, widgetSize.width),
      tl.dy.clamp(0, widgetSize.height),
      br.dx.clamp(0, widgetSize.width),
      br.dy.clamp(0, widgetSize.height),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final qualityColor = result.framingScore.color;
    final boxPaint = Paint()
      ..color = qualityColor.withOpacity(0.85)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final cornerPaint = Paint()
      ..color = qualityColor
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final dotPaint = Paint()
      ..color = qualityColor.withOpacity(0.9)
      ..style = PaintingStyle.fill;

    for (final face in result.faces) {
      final rect = _scaleRect(face.boundingBox);
      _drawCornerBox(canvas, rect, cornerPaint, boxPaint);
      _drawLandmarks(canvas, face, dotPaint);
      _drawFaceContour(canvas, face, qualityColor);
    }
  }

  void _drawCornerBox(Canvas canvas, Rect rect, Paint corner, Paint box) {
    const cornerLen = 20.0;
    canvas.drawRect(
      rect,
      Paint()
        ..color = box.color.withOpacity(0.15)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(rect, box);
    final pts = [
      [rect.topLeft, Offset(rect.left + cornerLen, rect.top)],
      [rect.topLeft, Offset(rect.left, rect.top + cornerLen)],
      [rect.topRight, Offset(rect.right - cornerLen, rect.top)],
      [rect.topRight, Offset(rect.right, rect.top + cornerLen)],
      [rect.bottomLeft, Offset(rect.left + cornerLen, rect.bottom)],
      [rect.bottomLeft, Offset(rect.left, rect.bottom - cornerLen)],
      [rect.bottomRight, Offset(rect.right - cornerLen, rect.bottom)],
      [rect.bottomRight, Offset(rect.right, rect.bottom - cornerLen)],
    ];
    for (final pair in pts) {
      canvas.drawLine(pair[0], pair[1], corner);
    }
  }

  void _drawLandmarks(Canvas canvas, Face face, Paint dot) {
    const landmarks = [
      FaceLandmarkType.leftEye,
      FaceLandmarkType.rightEye,
      FaceLandmarkType.noseBase,
      FaceLandmarkType.leftMouth,
      FaceLandmarkType.rightMouth,
      FaceLandmarkType.bottomMouth,
      FaceLandmarkType.leftEar,
      FaceLandmarkType.rightEar,
    ];
    for (final type in landmarks) {
      final lm = face.landmarks[type];
      if (lm == null) continue;
      final pos = _scale(lm.position.x.toDouble(), lm.position.y.toDouble());
      canvas.drawCircle(pos, 4, dot);
      canvas.drawCircle(
        pos,
        6,
        Paint()
          ..color = dot.color.withOpacity(0.3)
          ..style = PaintingStyle.fill,
      );
    }
  }

  void _drawFaceContour(Canvas canvas, Face face, Color color) {
    final contourPaint = Paint()
      ..color = color.withOpacity(0.4)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final contour = face.contours[FaceContourType.face];
    if (contour == null || contour.points.isEmpty) return;
    final path = Path();
    bool first = true;
    for (final pt in contour.points) {
      final pos = _scale(pt.x.toDouble(), pt.y.toDouble());
      if (first) {
        path.moveTo(pos.dx, pos.dy);
        first = false;
      } else {
        path.lineTo(pos.dx, pos.dy);
      }
    }
    path.close();
    canvas.drawPath(path, contourPaint);
  }

  @override
  bool shouldRepaint(_FaceOverlayPainter old) =>
      old.result != result || old.widgetSize != widgetSize;
}

// ─── Coaching Panel ────────────────────────────────────────────────

class FaceCoachingPanel extends StatelessWidget {
  final FaceAnalysisResult? result;

  const FaceCoachingPanel({super.key, this.result});

  @override
  Widget build(BuildContext context) {
    if (result == null) return _buildLoadingChip();
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _buildPanel(result!),
    );
  }

  Widget _buildLoadingChip() {
    return Container(
      key: const ValueKey('loading'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white54,
            ),
          ),
          SizedBox(width: 8),
          Text(
            'Analyse IA...',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildPanel(FaceAnalysisResult r) {
    final color = r.framingScore.color;
    return Column(
      key: ValueKey(r.framingScore.quality),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.65),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withOpacity(0.5), width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                r.hasFace ? Icons.face : Icons.face_retouching_off,
                color: color,
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                r.framingScore.label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 40,
                height: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: r.framingScore.score,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (r.coachingMessages.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              r.coachingMessages.first,
              style: const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ],
        if (r.hasFace) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _expressionChip(r.isSmiling ? '😊 Souriant' : '😐', r.isSmiling),
              const SizedBox(width: 4),
              _expressionChip(
                r.eyesOpen ? '👁️ Yeux ouverts' : '😴 Yeux fermés',
                r.eyesOpen,
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _expressionChip(String label, bool positive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: (positive ? const Color(0xFF10B981) : const Color(0xFF6B7280))
            .withOpacity(0.25),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: positive ? const Color(0xFF10B981) : Colors.white54,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
