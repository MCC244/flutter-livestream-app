/// Common enums used across the app

/// Stream platform
enum StreamPlatform { twitch, youtube, kick, customRtmp }

/// Stream quality
enum StreamQuality { p480, p720, p1080 }

/// Background type
enum BackgroundType { blur, solid, image, none }

/// AI Processing Status
enum AIProcessingStatus { idle, processing, ready, error }

/// Gesture types for recognition
enum GestureType {
  peaceSign,
  thumbsUp,
  openPalm,
  armsCrossed,
  pointingIndex,
  doubleThumbsUp,
}
