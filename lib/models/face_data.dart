/// Face Data Model
/// Represents detected face with landmarks and confidence score
/// Used for framing feedback, gaze detection, and expression analysis

import 'dart:ui';

class FaceData {
  final double x; // Normalized bounding box X (0.0 - 1.0)
  final double y; // Normalized bounding box Y (0.0 - 1.0)
  final double width; // Normalized width (0.0 - 1.0)
  final double height; // Normalized height (0.0 - 1.0)
  final double confidence; // Detection confidence (0.0 - 1.0)
  final List<Offset> landmarks; // 6 key facial landmarks
  final double headYaw; // Head rotation Y-axis (degrees)
  final double headPitch; // Head rotation X-axis (degrees)

  FaceData({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.confidence,
    required this.landmarks,
    this.headYaw = 0.0,
    this.headPitch = 0.0,
  });

  FaceData copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
    double? confidence,
    List<Offset>? landmarks,
  }) => FaceData(
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    confidence: confidence ?? this.confidence,
    landmarks: landmarks ?? this.landmarks,
  );
}
