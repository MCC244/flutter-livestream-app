import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/foundation.dart';

/// AI Processing Services Package
/// Provides on-device AI inference for camera processing
///
/// Services:
/// - Face Detection: Real-time face detection with landmark tracking
/// - Pose Detection: Body pose estimation for gesture recognition
/// - Image Segmentation: Background removal and replacement
/// - Text Recognition: OCR for environmental text detection

/// Base class for AI processing services
/// Handles common operations like frame processing and performance tracking
abstract class AIService {
  bool _isInitialized = false;
  bool _isProcessing = false;
  double _fps = 0.0;
  int _frameCount = 0;
  DateTime _lastFpsUpdate = DateTime.now();

  bool get isInitialized => _isInitialized;
  bool get isProcessing => _isProcessing;
  double get fps => _fps;

  /// Initialize the AI model
  Future<void> initialize();

  /// Process a camera frame
  /// Returns processing time in milliseconds
  Future<int> processFrame(Uint8List imageData, int width, int height);

  /// Update FPS counter
  void _updateFps() {
    _frameCount++;
    final now = DateTime.now();
    final elapsed = now.difference(_lastFpsUpdate).inMilliseconds;

    if (elapsed >= 1000) {
      _fps = (_frameCount * 1000) / elapsed;
      _frameCount = 0;
      _lastFpsUpdate = now;
    }
  }

  /// Dispose of resources
  void dispose() {
    _isInitialized = false;
  }
}

/// Face Detection Service
/// Uses MediaPipe Face Detection for real-time face tracking
///
/// Features:
/// - Face bounding box detection
/// - 6 face landmarks (eyes, nose, mouth corners)
/// - Face angle estimation
/// - Multiple face detection support
class FaceDetectionService extends AIService {
  final List<FaceDetectionResult> _results = [];
  List<FaceDetectionResult> get results => List.unmodifiable(_results);

  // Detection callbacks
  Function(FaceDetectionResult)? onFaceDetected;
  Function()? onFaceLost;

  @override
  Future<void> initialize() async {
    debugPrint('FaceDetectionService: Initializing...');

    // Simulate model loading
    await Future.delayed(const Duration(milliseconds: 500));

    _isInitialized = true;
    debugPrint('FaceDetectionService: Initialized successfully');
  }

  @override
  Future<int> processFrame(Uint8List imageData, int width, int height) async {
    if (!_isInitialized) return 0;

    final stopwatch = Stopwatch()..start();
    _isProcessing = true;

    try {
      // Perform face detection on background isolate
      final results = await compute(
        _detectFaces,
        _FrameData(imageData, width, height),
      );

      _results.clear();
      _results.addAll(results);

      _updateFps();

      // Trigger callbacks
      if (results.isNotEmpty && onFaceDetected != null) {
        onFaceDetected!(results.first);
      } else if (results.isEmpty && onFaceLost != null) {
        onFaceLost!();
      }
    } catch (e) {
      debugPrint('FaceDetectionService: Error processing frame - $e');
    }

    _isProcessing = false;
    stopwatch.stop();
    return stopwatch.elapsedMilliseconds;
  }

  /// Static method for background processing
  static List<FaceDetectionResult> _detectFaces(_FrameData data) {
    // In production, this would use MediaPipe Face Detection
    // For now, simulate detection with random results for demo

    // Simulate processing time
    final random = DateTime.now().millisecondsSinceEpoch % 100;
    if (random < 20) {
      // No face detected (20% chance)
      return [];
    }

    // Generate mock face detection result
    return [
      FaceDetectionResult(
        boundingBox: Rect.fromLTWH(0.3, 0.2, 0.4, 0.5),
        landmarks: [
          Offset(0.45, 0.35), // Left eye
          Offset(0.55, 0.35), // Right eye
          Offset(0.50, 0.45), // Nose
          Offset(0.45, 0.55), // Left mouth
          Offset(0.55, 0.55), // Right mouth
          Offset(0.50, 0.30), // Forehead
        ],
        confidence: 0.85 + (random % 15) / 100,
        faceAngle: (random % 10 - 5) * 1.0, // -5 to +5 degrees
      ),
    ];
  }

  /// Analyze face position and return coaching message
  String? getPositionFeedback(FaceDetectionResult face, Size screenSize) {
    final box = face.boundingBox;

    // Check if face is too close (box too large)
    if (box.width > 0.5 || box.height > 0.6) {
      return 'Too close - move back';
    }

    // Check if face is too far (box too small)
    if (box.width < 0.15 || box.height < 0.2) {
      return 'Move closer';
    }

    // Check horizontal position
    if (box.left < 0.15) {
      return 'Move right';
    }
    if (box.right > 0.85) {
      return 'Move left';
    }

    // Check vertical position
    if (box.top < 0.15) {
      return 'Move down';
    }
    if (box.bottom > 0.85) {
      return 'Move up';
    }

    // Check face angle
    if (face.faceAngle.abs() > 15) {
      return 'Face angle too extreme';
    }

    return null; // Good position
  }
}

/// Frame data for background processing
class _FrameData {
  final Uint8List imageData;
  final int width;
  final int height;

  _FrameData(this.imageData, this.width, this.height);
}

/// Face detection result model
class FaceDetectionResult {
  final Rect boundingBox;
  final List<Offset> landmarks;
  final double confidence;
  final double faceAngle;

  FaceDetectionResult({
    required this.boundingBox,
    required this.landmarks,
    required this.confidence,
    this.faceAngle = 0.0,
  });

  /// Calculate center point of face
  Offset get center => boundingBox.center;

  /// Check if face is centered in frame
  bool isCentered(double threshold) {
    final centerX = boundingBox.center.dx;
    return (centerX - 0.5).abs() < threshold;
  }

  /// Calculate distance from center
  double distanceFromCenter() {
    final centerX = boundingBox.center.dx;
    return (centerX - 0.5).abs();
  }
}

/// Pose Detection Service
/// Uses MediaPipe Pose for body pose estimation
///
/// Features:
/// - 33 body landmarks
/// - Hand gesture recognition
/// - Action recognition
class PoseDetectionService extends AIService {
  final List<PoseLandmark> _landmarks = [];
  List<PoseLandmark> get landmarks => List.unmodifiable(_landmarks);

  // Detection callbacks
  Function(List<PoseLandmark>)? onPoseDetected;

  @override
  Future<void> initialize() async {
    debugPrint('PoseDetectionService: Initializing...');

    // Simulate model loading
    await Future.delayed(const Duration(milliseconds: 500));

    _isInitialized = true;
    debugPrint('PoseDetectionService: Initialized successfully');
  }

  @override
  Future<int> processFrame(Uint8List imageData, int width, int height) async {
    if (!_isInitialized) return 0;

    final stopwatch = Stopwatch()..start();
    _isProcessing = true;

    try {
      final landmarks = await compute(
        _detectPose,
        _FrameData(imageData, width, height),
      );

      _landmarks.clear();
      _landmarks.addAll(landmarks);

      _updateFps();

      if (landmarks.isNotEmpty && onPoseDetected != null) {
        onPoseDetected!(landmarks);
      }
    } catch (e) {
      debugPrint('PoseDetectionService: Error processing frame - $e');
    }

    _isProcessing = false;
    stopwatch.stop();
    return stopwatch.elapsedMilliseconds;
  }

  /// Static method for background pose detection
  static List<PoseLandmark> _detectPose(_FrameData data) {
    // Simulate pose detection
    final random = DateTime.now().millisecondsSinceEpoch % 100;

    if (random < 30) {
      return []; // No pose detected
    }

    // Return mock landmarks for upper body
    return [
      PoseLandmark(name: 'nose', x: 0.5, y: 0.2, confidence: 0.9),
      PoseLandmark(name: 'left_eye', x: 0.48, y: 0.18, confidence: 0.85),
      PoseLandmark(name: 'right_eye', x: 0.52, y: 0.18, confidence: 0.85),
      PoseLandmark(name: 'left_shoulder', x: 0.4, y: 0.35, confidence: 0.9),
      PoseLandmark(name: 'right_shoulder', x: 0.6, y: 0.35, confidence: 0.9),
      PoseLandmark(name: 'left_elbow', x: 0.35, y: 0.5, confidence: 0.8),
      PoseLandmark(name: 'right_elbow', x: 0.65, y: 0.5, confidence: 0.8),
      PoseLandmark(name: 'left_wrist', x: 0.3, y: 0.65, confidence: 0.75),
      PoseLandmark(name: 'right_wrist', x: 0.7, y: 0.65, confidence: 0.75),
      PoseLandmark(name: 'left_hip', x: 0.45, y: 0.55, confidence: 0.85),
      PoseLandmark(name: 'right_hip', x: 0.55, y: 0.55, confidence: 0.85),
    ];
  }

  /// Check if specific pose is detected
  bool isPoseDetected(String poseName) {
    return _landmarks.any((lm) => lm.name == poseName && lm.confidence > 0.5);
  }

  /// Get specific landmark by name
  PoseLandmark? getLandmark(String name) {
    try {
      return _landmarks.firstWhere((lm) => lm.name == name);
    } catch (_) {
      return null;
    }
  }
}

/// Pose landmark model
class PoseLandmark {
  final String name;
  final double x;
  final double y;
  final double confidence;

  PoseLandmark({
    required this.name,
    required this.x,
    required this.y,
    required this.confidence,
  });

  Offset get position => Offset(x, y);
}

/// Image Segmentation Service
/// Uses MediaPipe Selfie Segmentation for background removal
///
/// Features:
/// - Real-time person segmentation
/// - Background blur effect
/// - Background replacement
class ImageSegmentationService extends AIService {
  Image? _segmentationMask;
  Image? get segmentationMask => _segmentationMask;

  // Segmentation callbacks
  Function(Image)? onSegmentationComplete;

  @override
  Future<void> initialize() async {
    debugPrint('ImageSegmentationService: Initializing...');

    // Simulate model loading
    await Future.delayed(const Duration(milliseconds: 500));

    _isInitialized = true;
    debugPrint('ImageSegmentationService: Initialized successfully');
  }

  @override
  Future<int> processFrame(Uint8List imageData, int width, int height) async {
    if (!_isInitialized) return 0;

    final stopwatch = Stopwatch()..start();
    _isProcessing = true;

    try {
      // Perform segmentation
      _segmentationMask = await compute(
        _segmentImage,
        _FrameData(imageData, width, height),
      );

      _updateFps();

      if (_segmentationMask != null && onSegmentationComplete != null) {
        onSegmentationComplete!(_segmentationMask!);
      }
    } catch (e) {
      debugPrint('ImageSegmentationService: Error processing frame - $e');
    }

    _isProcessing = false;
    stopwatch.stop();
    return stopwatch.elapsedMilliseconds;
  }

  /// Static method for background segmentation
  static Image? _segmentImage(_FrameData data) {
    // In production, this would use MediaPipe Selfie Segmentation
    // For now, return null to indicate no custom segmentation applied
    return null;
  }

  /// Apply blur effect to background
  Future<Image?> applyBlurEffect(
    Image sourceImage,
    Image maskImage,
    double blurRadius,
  ) async {
    // In production, apply gaussian blur to non-person regions
    return sourceImage;
  }

  /// Replace background with solid color
  Future<Image?> replaceBackground(
    Image sourceImage,
    Image maskImage,
    Color replacementColor,
  ) async {
    // In production, replace background using mask
    return sourceImage;
  }
}

/// Text Recognition Service (OCR)
/// Uses MediaPipe Text Recognition for reading text in frame
///
/// Features:
/// - Real-time text detection
/// - Text recognition with confidence
/// - Styled overlay rendering
class TextRecognitionService extends AIService {
  final List<RecognizedText> _recognizedTexts = [];
  List<RecognizedText> get recognizedTexts =>
      List.unmodifiable(_recognizedTexts);

  // Detection callbacks
  Function(List<RecognizedText>)? onTextRecognized;

  @override
  Future<void> initialize() async {
    debugPrint('TextRecognitionService: Initializing...');

    // Simulate model loading
    await Future.delayed(const Duration(milliseconds: 500));

    _isInitialized = true;
    debugPrint('TextRecognitionService: Initialized successfully');
  }

  @override
  Future<int> processFrame(Uint8List imageData, int width, int height) async {
    if (!_isInitialized) return 0;

    final stopwatch = Stopwatch()..start();
    _isProcessing = true;

    try {
      final texts = await compute(
        _recognizeText,
        _FrameData(imageData, width, height),
      );

      _recognizedTexts.clear();
      _recognizedTexts.addAll(texts);

      _updateFps();

      if (texts.isNotEmpty && onTextRecognized != null) {
        onTextRecognized!(texts);
      }
    } catch (e) {
      debugPrint('TextRecognitionService: Error processing frame - $e');
    }

    _isProcessing = false;
    stopwatch.stop();
    return stopwatch.elapsedMilliseconds;
  }

  /// Static method for background OCR
  static List<RecognizedText> _recognizeText(_FrameData data) {
    // Simulate text recognition
    final random = DateTime.now().millisecondsSinceEpoch % 100;

    if (random < 70) {
      return []; // No text detected (70% of frames)
    }

    // Return mock recognized text
    return [
      RecognizedText(
        text: 'STREAMVISION',
        boundingBox: Rect.fromLTWH(0.1, 0.1, 0.3, 0.05),
        confidence: 0.85,
      ),
    ];
  }

  /// Clear all recognized texts
  void clearTexts() {
    _recognizedTexts.clear();
  }
}

/// Recognized text model
class RecognizedText {
  final String text;
  final Rect boundingBox;
  final double confidence;

  RecognizedText({
    required this.text,
    required this.boundingBox,
    required this.confidence,
  });
}
