/// Text Overlay Model
/// Represents detected text from OCR with position and confidence
/// Used for real-time text highlighting and reading assistance

import 'dart:ui';

class TextOverlay {
  final String text;
  final double x; // Normalized X position (0.0 - 1.0)
  final double y; // Normalized Y position (0.0 - 1.0)
  final double confidence; // Detection confidence (0.0 - 1.0)
  final double fontSize; // Computed font size based on text size
  final Color? color; // Auto-determined color for contrast

  TextOverlay({
    required this.text,
    required this.x,
    required this.y,
    required this.confidence,
    this.fontSize = 14.0,
    this.color,
  });

  TextOverlay copyWith({
    String? text,
    double? x,
    double? y,
    double? confidence,
    double? fontSize,
  }) => TextOverlay(
    text: text ?? this.text,
    x: x ?? this.x,
    y: y ?? this.y,
    confidence: confidence ?? this.confidence,
    fontSize: fontSize ?? this.fontSize,
    color: color,
  );
}
