/// HUD Metrics Model
/// Real-time streaming metrics displayed in the camera HUD
///
/// Contains:
/// - Recording timer
/// - Framing score (0-100)
/// - Light quality score
/// - Audio level
/// - AI processing FPS

class HudMetrics {
  final bool isRecording;
  final int recordingTimer;
  final int framingScore;
  final String lightQuality;
  final int lightScore;
  final int audioLevel;
  final double aiFps;

  const HudMetrics({
    this.isRecording = false,
    this.recordingTimer = 0,
    this.framingScore = 0,
    this.lightQuality = 'poor',
    this.lightScore = 0,
    this.audioLevel = 0,
    this.aiFps = 0.0,
  });

  HudMetrics copyWith({
    bool? isRecording,
    int? recordingTimer,
    int? framingScore,
    String? lightQuality,
    int? lightScore,
    int? audioLevel,
    double? aiFps,
  }) => HudMetrics(
    isRecording: isRecording ?? this.isRecording,
    recordingTimer: recordingTimer ?? this.recordingTimer,
    framingScore: framingScore ?? this.framingScore,
    lightQuality: lightQuality ?? this.lightQuality,
    lightScore: lightScore ?? this.lightScore,
    audioLevel: audioLevel ?? this.audioLevel,
    aiFps: aiFps ?? this.aiFps,
  );
}
