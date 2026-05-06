/// Gesture types for recognition
enum GestureType {
  peaceSign,
  thumbsUp,
  openPalm,
  armsCrossed,
  pointingIndex,
  doubleThumbsUp,
}

/// AI Processing Status
enum AIProcessingStatus { idle, processing, ready, error }

/// Hand landmark model (MediaPipe Hands format)
class HandLandmark {
  final int index;
  final double x;
  final double y;
  final double z;

  const HandLandmark({
    required this.index,
    required this.x,
    required this.y,
    required this.z,
  });

  /// Create from normalized coordinates (0.0 to 1.0)
  factory HandLandmark.fromNormalized({
    required int index,
    required double x,
    required double y,
    double z = 0.0,
  }) {
    return HandLandmark(index: index, x: x, y: y, z: z);
  }

  @override
  String toString() =>
      'HandLandmark($index: ${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}, ${z.toStringAsFixed(2)})';
}
