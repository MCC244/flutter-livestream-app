import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PoseDetectionResult {
  final List<Pose> poses;
  final PoseClassification classification;
  final List<String> postureAlerts;
  final List<String> detectedGestures;
  final double overallConfidence;
  final DateTime timestamp;

  const PoseDetectionResult({
    required this.poses,
    required this.classification,
    required this.postureAlerts,
    required this.detectedGestures,
    required this.overallConfidence,
    required this.timestamp,
  });

  bool get hasPose => poses.isNotEmpty;
  Pose? get primaryPose => poses.isEmpty ? null : poses.first;

  static PoseDetectionResult get empty => PoseDetectionResult(
    poses: [],
    classification: PoseClassification.unknown,
    postureAlerts: [],
    detectedGestures: [],
    overallConfidence: 0,
    timestamp: DateTime.now(),
  );
}

enum PoseClassification {
  standing('Debout', '🧍', Color(0xFF10B981)),
  sitting('Assis', '🪑', Color(0xFF06B6D4)),
  armsRaised('Bras levés', '🙌', Color(0xFFF59E0B)),
  armsCrossed('Bras croisés', '🤷', Color(0xFF8B5CF6)),
  waving('Salut', '👋', Color(0xFFEC4899)),
  unknown('Analyse...', '🔍', Color(0xFF6B7280));

  final String label;
  final String emoji;
  final Color color;
  const PoseClassification(this.label, this.emoji, this.color);
}

class PoseDetectionMLService {
  PoseDetector? _detector;
  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _isEnabled = true;

  Function(PoseDetectionResult)? onResult;
  Function(String)? onError;

  DateTime _lastProcess = DateTime.fromMillisecondsSinceEpoch(0);
  static const _minInterval = Duration(milliseconds: 83);

  bool get isInitialized => _isInitialized;
  bool get isEnabled => _isEnabled;

  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      final options = PoseDetectorOptions(mode: PoseDetectionMode.stream);
      _detector = PoseDetector(options: options);
      _isInitialized = true;
      debugPrint('✅ PoseDetectionMLService: Initialized');
    } catch (e) {
      onError?.call('Erreur init PoseDetection: $e');
      debugPrint('❌ PoseDetectionMLService init error: $e');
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
      final poses = await _detector!.processImage(inputImage);
      onResult?.call(_buildResult(poses));
    } catch (e) {
      onError?.call('Erreur pose: $e');
      debugPrint('❌ PoseDetectionMLService.analyzeImageFile: $e');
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
      final poses = await _detector!.processImage(inputImage);
      final result = _buildResult(poses);
      onResult?.call(result);
    } catch (e) {
      onError?.call('Erreur pose: $e');
    } finally {
      _isProcessing = false;
    }
  }

  PoseDetectionResult _buildResult(List<Pose> poses) {
    if (poses.isEmpty) return PoseDetectionResult.empty;
    final pose = poses.first;
    final landmarks = pose.landmarks;
    final confidence = _calcOverallConfidence(landmarks);
    final classification = _classifyPose(landmarks);
    final alerts = _computeAlerts(landmarks);
    final gestures = _detectGestures(landmarks);
    return PoseDetectionResult(
      poses: poses,
      classification: classification,
      postureAlerts: alerts,
      detectedGestures: gestures,
      overallConfidence: confidence,
      timestamp: DateTime.now(),
    );
  }

  PoseClassification _classifyPose(Map<PoseLandmarkType, PoseLandmark> lm) {
    if (_armsRaised(lm)) return PoseClassification.armsRaised;
    if (_armsCrossed(lm)) return PoseClassification.armsCrossed;
    if (_isWaving(lm)) return PoseClassification.waving;

    final leftHip = lm[PoseLandmarkType.leftHip];
    final leftKnee = lm[PoseLandmarkType.leftKnee];
    final rightHip = lm[PoseLandmarkType.rightHip];
    final rightKnee = lm[PoseLandmarkType.rightKnee];

    if (leftHip != null &&
        leftKnee != null &&
        rightHip != null &&
        rightKnee != null) {
      final hipY = (leftHip.y + rightHip.y) / 2;
      final kneeY = (leftKnee.y + rightKnee.y) / 2;
      final diff = kneeY - hipY;
      if (diff.abs() < 60) return PoseClassification.sitting;
      return PoseClassification.standing;
    }
    return PoseClassification.unknown;
  }

  bool _armsRaised(Map<PoseLandmarkType, PoseLandmark> lm) {
    final lw = lm[PoseLandmarkType.leftWrist];
    final rw = lm[PoseLandmarkType.rightWrist];
    final ls = lm[PoseLandmarkType.leftShoulder];
    final rs = lm[PoseLandmarkType.rightShoulder];
    if (lw == null || rw == null || ls == null || rs == null) return false;
    return lw.y < ls.y && rw.y < rs.y;
  }

  bool _armsCrossed(Map<PoseLandmarkType, PoseLandmark> lm) {
    final lw = lm[PoseLandmarkType.leftWrist];
    final rw = lm[PoseLandmarkType.rightWrist];
    final le = lm[PoseLandmarkType.leftElbow];
    final re = lm[PoseLandmarkType.rightElbow];
    if (lw == null || rw == null || le == null || re == null) return false;
    return (lw.x > rw.x) && (lw.likelihood > 0.6) && (rw.likelihood > 0.6);
  }

  bool _isWaving(Map<PoseLandmarkType, PoseLandmark> lm) {
    final lw = lm[PoseLandmarkType.leftWrist];
    final rw = lm[PoseLandmarkType.rightWrist];
    final ls = lm[PoseLandmarkType.leftShoulder];
    final rs = lm[PoseLandmarkType.rightShoulder];
    if (lw == null || rw == null || ls == null || rs == null) return false;
    final leftUp = lw.y < ls.y - 40;
    final rightUp = rw.y < rs.y - 40;
    return leftUp != rightUp;
  }

  List<String> _computeAlerts(Map<PoseLandmarkType, PoseLandmark> lm) {
    final alerts = <String>[];
    final ls = lm[PoseLandmarkType.leftShoulder];
    final rs = lm[PoseLandmarkType.rightShoulder];
    if (ls != null && rs != null) {
      if ((ls.y - rs.y).abs() > 40) alerts.add('⚠️ Redressez vos épaules');
    }
    final nose = lm[PoseLandmarkType.nose];
    final le = lm[PoseLandmarkType.leftEar];
    final re = lm[PoseLandmarkType.rightEar];
    if (nose != null && le != null && re != null) {
      final earMidX = (le.x + re.x) / 2;
      if ((nose.x - earMidX).abs() > 30) {
        alerts.add('💡 Gardez la tête droite');
      }
    }
    return alerts;
  }

  List<String> _detectGestures(Map<PoseLandmarkType, PoseLandmark> lm) {
    final gestures = <String>[];
    if (_armsRaised(lm)) gestures.add('🙌 Bras levés');
    if (_isWaving(lm)) gestures.add('👋 Salut');
    if (_armsCrossed(lm)) gestures.add('🤷 Bras croisés');
    return gestures;
  }

  double _calcOverallConfidence(Map<PoseLandmarkType, PoseLandmark> lm) {
    if (lm.isEmpty) return 0;
    final total = lm.values.fold<double>(0, (sum, l) => sum + l.likelihood);
    return total / lm.length;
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
      debugPrint('❌ PoseDetectionMLService._buildInputImage: $e');
      return null;
    }
  }

  void toggleEnabled() => _isEnabled = !_isEnabled;
  void setEnabled(bool value) => _isEnabled = value;

  Future<void> dispose() async {
    onResult = null;
    onError = null;
    await _detector?.close();
    _detector = null;
    _isInitialized = false;
    debugPrint('🧹 PoseDetectionMLService: Disposed');
  }
}

// ─── Skeleton Overlay ──────────────────────────────────────────────

class PoseSkeletonOverlay extends StatelessWidget {
  final PoseDetectionResult? result;
  final Size previewSize;
  final bool showSkeleton;

  const PoseSkeletonOverlay({
    super.key,
    required this.result,
    required this.previewSize,
    this.showSkeleton = true,
  });

  @override
  Widget build(BuildContext context) {
    if (result == null || !result!.hasPose) return const SizedBox.shrink();
    return CustomPaint(
      size: previewSize,
      painter: _SkeletonPainter(
        pose: result!.primaryPose!,
        previewSize: previewSize,
        showSkeleton: showSkeleton,
        confidence: result!.overallConfidence,
      ),
    );
  }
}

class _SkeletonPainter extends CustomPainter {
  final Pose pose;
  final Size previewSize;
  final bool showSkeleton;
  final double confidence;

  _SkeletonPainter({
    required this.pose,
    required this.previewSize,
    required this.showSkeleton,
    required this.confidence,
  });

  static const _connections = [
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (!showSkeleton) return;
    final lm = pose.landmarks;
    final alpha = (confidence * 255).clamp(80, 255).toInt();

    final linePaint = Paint()
      ..color = Color.fromARGB(alpha, 124, 58, 237)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final glowPaint = Paint()
      ..color = Color.fromARGB((alpha * 0.3).toInt(), 124, 58, 237)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final dotPaint = Paint()
      ..color = Color.fromARGB(alpha, 236, 72, 153)
      ..style = PaintingStyle.fill;

    for (final conn in _connections) {
      final a = lm[conn[0]];
      final b = lm[conn[1]];
      if (a == null || b == null) continue;
      if (a.likelihood < 0.4 || b.likelihood < 0.4) continue;
      final ptA = _toCanvas(a, size);
      final ptB = _toCanvas(b, size);
      canvas.drawLine(ptA, ptB, glowPaint);
      canvas.drawLine(ptA, ptB, linePaint);
    }

    for (final entry in lm.entries) {
      final landmark = entry.value;
      if (landmark.likelihood < 0.5) continue;
      final pt = _toCanvas(landmark, size);
      final radius = 4.0 + landmark.likelihood * 2;
      canvas.drawCircle(
        pt,
        radius + 2,
        Paint()..color = Colors.black.withOpacity(0.3),
      );
      canvas.drawCircle(pt, radius, dotPaint);
    }
  }

  Offset _toCanvas(PoseLandmark lm, Size size) {
    return Offset(
      lm.x * size.width / previewSize.width,
      lm.y * size.height / previewSize.height,
    );
  }

  @override
  bool shouldRepaint(_SkeletonPainter old) =>
      old.pose != pose || old.previewSize != previewSize;
}

// ─── HUD Widget ────────────────────────────────────────────────────

class PoseClassificationHUD extends StatelessWidget {
  final PoseDetectionResult? result;

  const PoseClassificationHUD({super.key, this.result});

  @override
  Widget build(BuildContext context) {
    if (result == null || !result!.hasPose) return const SizedBox.shrink();
    final cls = result!.classification;
    final conf = result!.overallConfidence;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cls.color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(cls.emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                cls.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${(conf * 100).toStringAsFixed(0)}% confiance',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
