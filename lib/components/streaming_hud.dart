import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:stream_vision_ai/models/hud_metrics.dart';
import 'package:stream_vision_ai/models/scene_mode.dart';
import '../utils/theme.dart';

/// Streaming HUD Component
/// Displays real-time metrics and status indicators during streaming
///
/// Features:
/// - Recording timer
/// - Framing score indicator
/// - Light quality meter
/// - Audio level visualization
/// - Scene mode indicator
class StreamingHUD extends StatelessWidget {
  final HudMetrics metrics;
  final bool isLive;

  const StreamingHUD({super.key, required this.metrics, this.isLive = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withOpacity(0.6), Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left side - Live badge and timer
          Row(
            children: [
              if (isLive) const LiveBadge(),
              if (metrics.isRecording) ...[
                if (isLive) const SizedBox(width: AppSpacing.sm),
                RecordingTimer(timer: metrics.recordingTimer),
              ],
            ],
          ),

          // Right side - Metrics
          Row(
            children: [
              FramingScoreIndicator(score: metrics.framingScore),
              const SizedBox(width: AppSpacing.sm),
              LightQualityIndicator(
                quality: metrics.lightQuality,
                score: metrics.lightScore,
              ),
              const SizedBox(width: AppSpacing.sm),
              AudioLevelIndicator(level: metrics.audioLevel),
            ],
          ),
        ],
      ),
    );
  }
}

/// Live Badge Widget
/// Animated badge indicating active stream with pulse effect
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.error,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        boxShadow: [
          BoxShadow(
            color: AppColors.error.withOpacity(0.5),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Pulsing dot
          Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              )
              .animate(onPlay: (controller) => controller.repeat())
              .scale(
                begin: const Offset(1.0, 1.0),
                end: const Offset(1.3, 1.3),
                duration: 600.ms,
              )
              .then()
              .scale(
                begin: const Offset(1.3, 1.3),
                end: const Offset(1.0, 1.0),
                duration: 600.ms,
              ),
          const SizedBox(width: 6),
          const Text(
            'LIVE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Recording Timer Widget
/// Displays elapsed recording time in MM:SS format
class RecordingTimer extends StatefulWidget {
  final int timer;

  const RecordingTimer({super.key, required this.timer});

  @override
  State<RecordingTimer> createState() => _RecordingTimerState();
}

class _RecordingTimerState extends State<RecordingTimer> {
  @override
  Widget build(BuildContext context) {
    final minutes = widget.timer ~/ 60;
    final seconds = widget.timer % 60;
    final formattedTime =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.glassDark,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.error.withOpacity(0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.fiber_manual_record, size: 12, color: AppColors.error),
          const SizedBox(width: 6),
          Text(
            formattedTime,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.getTextPrimary(isDark),
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Framing Score Indicator
/// Circular progress indicator showing composition quality (0-100)
class FramingScoreIndicator extends StatelessWidget {
  final int score;

  const FramingScoreIndicator({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    Color scoreColor;
    String label;

    if (score >= 80) {
      scoreColor = AppColors.success;
      label = 'Excellent';
    } else if (score >= 60) {
      scoreColor = AppColors.warning;
      label = 'Good';
    } else {
      scoreColor = AppColors.error;
      label = 'Poor';
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.glassDark,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Score circle
          SizedBox(
            width: 24,
            height: 24,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 3,
                  backgroundColor: AppColors.glassLight,
                  valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                ),
                Text(
                  '$score',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                    color: AppColors.getTextPrimary(isDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Framing',
                style: TextStyle(
                  fontSize: 8,
                  color: AppColors.getTextTertiary(isDark),
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: scoreColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Light Quality Indicator
/// Shows ambient lighting quality with icon and score
class LightQualityIndicator extends StatelessWidget {
  final String quality;
  final int score;

  const LightQualityIndicator({
    super.key,
    required this.quality,
    required this.score,
  });

  IconData get _icon {
    switch (quality.toLowerCase()) {
      case 'excellent':
        return Icons.wb_sunny;
      case 'good':
        return Icons.wb_cloudy;
      case 'poor':
        return Icons.cloud;
      default:
        return Icons.wb_sunny;
    }
  }

  Color _color(BuildContext context) {
    switch (quality.toLowerCase()) {
      case 'excellent':
        return AppColors.success;
      case 'good':
        return AppColors.warning;
      case 'poor':
        return AppColors.error;
      default:
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AppColors.getTextSecondary(isDark);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.glassDark,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 14, color: _color(context)),
          const SizedBox(width: 4),
          Text(
            '$score%',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: _color(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// Audio Level Indicator
/// Real-time audio level visualization with bar graph
class AudioLevelIndicator extends StatelessWidget {
  final int level;

  const AudioLevelIndicator({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.glassDark,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mic, size: 14, color: AppColors.getTextSecondary(isDark)),
          const SizedBox(width: 4),
          // Level bars
          SizedBox(
            width: 30,
            height: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(4, (index) {
                final threshold = (index + 1) * 25;
                final isActive = level >= threshold;
                Color barColor;

                if (index < 2) {
                  barColor = isActive
                      ? AppColors.success
                      : AppColors.glassLight;
                } else if (index < 3) {
                  barColor = isActive
                      ? AppColors.warning
                      : AppColors.glassLight;
                } else {
                  barColor = isActive ? AppColors.error : AppColors.glassLight;
                }

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  width: 4,
                  height: isActive ? 6 + index * 2.0 : 4,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(1),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Coaching Toast Widget
/// Displays AI coaching messages as subtle bottom notifications
class CoachingToast extends StatelessWidget {
  final String message;
  final String type;

  const CoachingToast({super.key, required this.message, this.type = 'info'});

  Color get _backgroundColor {
    switch (type) {
      case 'success':
        return AppColors.success.withOpacity(0.9);
      case 'warning':
        return AppColors.warning.withOpacity(0.9);
      case 'error':
        return AppColors.error.withOpacity(0.9);
      default:
        return AppColors.glassDark.withOpacity(0.95);
    }
  }

  IconData get _icon {
    switch (type) {
      case 'success':
        return Icons.check_circle;
      case 'warning':
        return Icons.warning;
      case 'error':
        return Icons.error;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: _backgroundColor,
            borderRadius: BorderRadius.circular(AppRadius.full),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_icon, size: 16, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 200.ms)
        .slideY(begin: 0.5, end: 0, curve: Curves.easeOut)
        .then(delay: 2.seconds)
        .fadeOut(duration: 300.ms)
        .slideY(begin: 0, end: 0.5, curve: Curves.easeIn);
  }
}

/// Scene Switcher Drawer
/// Slide-up panel for switching between camera modes
class SceneSwitcherDrawer extends StatelessWidget {
  final SceneMode currentScene;
  final Function(SceneMode) onSceneSelect;
  final VoidCallback onClose;

  const SceneSwitcherDrawer({
    super.key,
    required this.currentScene,
    required this.onSceneSelect,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.darkSurface.withOpacity(0.95),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.getTextTertiary(isDark),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Scene Modes',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.getTextPrimary(isDark),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: AppColors.getTextSecondary(isDark),
                    ),
                    onPressed: onClose,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Scene options
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _buildSceneOption(
                    SceneMode.portrait,
                    Icons.person,
                    'Portrait',
                    'Single face focus',
                    context,
                  ),
                  _buildSceneOption(
                    SceneMode.wide,
                    Icons.people,
                    'Wide',
                    'Multiple faces',
                    context,
                  ),
                  _buildSceneOption(
                    SceneMode.screenHighlight,
                    Icons.desktop_windows,
                    'Screen',
                    'Device in frame',
                    context,
                  ),
                  _buildSceneOption(
                    SceneMode.defaultMode,
                    Icons.crop_free,
                    'Standard',
                    'Default mode',
                    context,
                  ),
                ],
              ),
              SizedBox(
                height: MediaQuery.of(context).padding.bottom + AppSpacing.md,
              ),
            ],
          ),
        )
        .animate()
        .fadeIn(duration: 200.ms)
        .slideY(begin: 1, end: 0, curve: Curves.easeOut);
  }

  Widget _buildSceneOption(
    SceneMode mode,
    IconData icon,
    String title,
    String subtitle,
    BuildContext context,
  ) {
    final isSelected = currentScene == mode;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => onSceneSelect(mode),
      child: Container(
        width: (MediaQuery.of(context).size.width - 48 - 24) / 2,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withOpacity(0.2)
              : AppColors.glassMedium,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected
                  ? AppColors.primary
                  : AppColors.getTextSecondary(isDark),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? AppColors.primary
                    : AppColors.getTextPrimary(isDark),
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.getTextTertiary(isDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
