import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:stream_vision_ai/models/enums.dart';
import 'package:stream_vision_ai/models/face_data.dart';
import '../utils/theme.dart';

/// Gesture Indicator Widget
class GestureIndicator extends StatelessWidget {
  final GestureType? gesture;
  final double confidence;
  final double? x;
  final double? y;

  const GestureIndicator({
    super.key,
    required this.gesture,
    required this.confidence,
    this.x,
    this.y,
  });

  @override
  Widget build(BuildContext context) {
    if (gesture == null) return const SizedBox.shrink();

    return SizedBox(
      width: 80,
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer ring
          Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _getGestureColor(context).withOpacity(0.5),
                    width: 3,
                  ),
                ),
              )
              .animate(onPlay: (controller) => controller.repeat())
              .scale(
                begin: const Offset(0.9, 0.9),
                end: const Offset(1.1, 1.1),
                duration: 500.ms,
              )
              .then()
              .scale(
                begin: const Offset(1.1, 1.1),
                end: const Offset(0.9, 0.9),
                duration: 500.ms,
              ),
          // Inner circle
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: _getGestureColor(context).withOpacity(0.3),
              shape: BoxShape.circle,
              border: Border.all(color: _getGestureColor(context), width: 2),
            ),
            child: Icon(
              _getGestureIcon(),
              color: _getGestureColor(context),
              size: 24,
            ),
          ),
          // Confidence
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${(confidence * 100).toInt()}%',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getGestureIcon() {
    switch (gesture) {
      case GestureType.peaceSign:
        return Icons.vpn_key;
      case GestureType.thumbsUp:
        return Icons.thumb_up;
      case GestureType.openPalm:
        return Icons.pan_tool;
      case GestureType.armsCrossed:
        return Icons.close;
      case GestureType.pointingIndex:
        return Icons.touch_app;
      case GestureType.doubleThumbsUp:
        return Icons.celebration;
      default:
        return Icons.gesture;
    }
  }

  Color _getGestureColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    switch (gesture) {
      case GestureType.peaceSign:
        return AppColors.primary;
      case GestureType.thumbsUp:
        return AppColors.accent;
      case GestureType.openPalm:
        return AppColors.warning;
      case GestureType.armsCrossed:
        return AppColors.error;
      case GestureType.pointingIndex:
        return AppColors.accent;
      case GestureType.doubleThumbsUp:
        return AppColors.success;
      default:
        return AppColors.getTextSecondary(isDark);
    }
  }
}

/// Viewer Count Widget
class ViewerCountWidget extends StatelessWidget {
  final int count;
  final StreamPlatform platform;

  const ViewerCountWidget({
    super.key,
    required this.count,
    required this.platform,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.glassDark,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getPlatformIcon(), size: 16, color: _getPlatformColor(isDark)),
          const SizedBox(width: 6),
          Icon(
            Icons.visibility,
            size: 14,
            color: AppColors.getTextSecondary(isDark),
          ),
          const SizedBox(width: 4),
          Text(
            _formatCount(count),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.getTextPrimary(isDark),
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  IconData _getPlatformIcon() {
    switch (platform) {
      case StreamPlatform.twitch:
        return Icons.smart_display;
      case StreamPlatform.youtube:
        return Icons.play_circle_filled;
      default:
        return Icons.live_tv;
    }
  }

  Color _getPlatformColor(bool isDark) {
    switch (platform) {
      case StreamPlatform.twitch:
        return const Color(0xFF9146FF);
      case StreamPlatform.youtube:
        return AppColors.error;
      default:
        return AppColors.getTextSecondary(isDark);
    }
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}

/// AI Status Indicator
class AIStatusIndicator extends StatelessWidget {
  final bool isProcessing;
  final double fps;
  final String status;

  const AIStatusIndicator({
    super.key,
    this.isProcessing = true,
    this.fps = 30.0,
    this.status = 'AI Active',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.glassDark,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isProcessing ? AppColors.success : AppColors.error,
                  shape: BoxShape.circle,
                ),
              )
              .animate(target: isProcessing ? 1 : 0)
              .scale(
                begin: const Offset(1, 1),
                end: const Offset(1.3, 1.3),
                duration: 500.ms,
              )
              .then()
              .scale(
                begin: const Offset(1.3, 1.3),
                end: const Offset(1, 1),
                duration: 500.ms,
              ),
          const SizedBox(width: 6),
          Text(
            '${fps.toStringAsFixed(0)} FPS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppColors.success,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status,
            style: TextStyle(
              fontSize: 10,
              color: AppColors.getTextTertiary(isDark),
            ),
          ),
        ],
      ),
    );
  }
}

/// Face Detection Overlay
class FaceDetectionOverlay extends StatelessWidget {
  final List<FaceData> faces;
  final Size imageSize;

  const FaceDetectionOverlay({
    super.key,
    required this.faces,
    required this.imageSize,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: imageSize,
      painter: FaceLandmarkPainter(faces: faces),
    );
  }
}

class FaceLandmarkPainter extends CustomPainter {
  final List<FaceData> faces;

  FaceLandmarkPainter({required this.faces});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withOpacity(0.7)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final pointPaint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.fill;

    for (final face in faces) {
      final rect = Rect.fromLTWH(
        face.x * size.width,
        face.y * size.height,
        face.width * size.width,
        face.height * size.height,
      );
      canvas.drawRect(rect, paint);

      for (final point in face.landmarks) {
        canvas.drawCircle(
          Offset(point.dx * size.width, point.dy * size.height),
          4,
          pointPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(FaceLandmarkPainter oldDelegate) =>
      faces != oldDelegate.faces;
}
