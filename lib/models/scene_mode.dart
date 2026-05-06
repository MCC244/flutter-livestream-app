/// Scene Mode Model - Camera framing presets
///
/// These presets optimize AI processing for different use cases:
/// - Portrait: Single face optimization (selfie/streaming)
/// - Wide: Multiple people (panels/interviews)
/// - Screen Highlight: Device/screen in frame (tech reviews)
/// - Default: General purpose

enum SceneMode { portrait, wide, screenHighlight, defaultMode }

class SceneModeInfo {
  final SceneMode mode;
  final String name;
  final String description;
  final double aiSensitivity;
  final bool autoFramingEnabled;

  const SceneModeInfo({
    required this.mode,
    required this.name,
    required this.description,
    required this.aiSensitivity,
    this.autoFramingEnabled = true,
  });
}

/// Scene mode presets
const List<SceneModeInfo> sceneModes = [
  SceneModeInfo(
    mode: SceneMode.portrait,
    name: 'Portrait',
    description: 'Single face focus - Perfect for streaming',
    aiSensitivity: 1.2,
  ),
  SceneModeInfo(
    mode: SceneMode.wide,
    name: 'Wide',
    description: 'Multiple faces - Group calls & panels',
    aiSensitivity: 0.8,
  ),
  SceneModeInfo(
    mode: SceneMode.screenHighlight,
    name: 'Screen',
    description: 'Device/screen detection - Tech reviews',
    aiSensitivity: 1.0,
    autoFramingEnabled: false,
  ),
  SceneModeInfo(
    mode: SceneMode.defaultMode,
    name: 'Standard',
    description: 'Balanced detection for all scenarios',
    aiSensitivity: 1.0,
  ),
];
