import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../store/app_store.dart';
import '../models/gesture_model.dart';

/// Gesture Recognition Service
/// Handles hand gesture detection and mapping to actions
///
/// Supported Gestures:
/// 1. Peace Sign (✌️) -> Start/Stop recording
/// 2. Thumbs Up (👍) -> Take photo
/// 3. Open Palm (✋) -> Pause stream
/// 4. Arms Crossed (🤜🤛) -> Cut to black
/// 5. Pointing Index (👆) -> Zoom highlight
/// 6. Double Thumbs Up (👍👍) -> Trigger reaction overlay
///
/// Performance Requirements:
/// - Response time < 200ms
/// - Confidence threshold: 0.7
/// - Hold duration for confirmation: 500ms
class GestureRecognitionService {
  final AppStore _appStore;

  // Gesture detection state
  GestureType? _currentGesture;
  double _currentConfidence = 0.0;
  DateTime? _gestureStartTime;
  bool _isGestureConfirmed = false;

  // Configuration
  static const double confidenceThreshold = 0.7;
  static const Duration holdDuration = Duration(milliseconds: 500);
  static const Duration cooldownDuration = Duration(milliseconds: 1000);

  DateTime? _lastGestureTime;
  GestureType? _lastRecognizedGesture;

  // Processing state
  bool _isInitialized = false;
  bool _isEnabled = true;

  // Callbacks
  Function(GestureType, double)? onGestureDetected;
  Function(GestureType)? onGestureConfirmed;
  Function()? onGestureCleared;

  GestureRecognitionService(this._appStore);

  bool get isInitialized => _isInitialized;
  bool get isEnabled => _isEnabled;
  GestureType? get currentGesture => _currentGesture;
  double get currentConfidence => _currentConfidence;

  /// Initialize the gesture recognition system
  Future<void> initialize() async {
    debugPrint('GestureRecognitionService: Initializing...');

    // In production, this would initialize MediaPipe Hands
    // Simulate initialization delay
    await Future.delayed(const Duration(milliseconds: 300));

    _isInitialized = true;
    debugPrint('GestureRecognitionService: Initialized successfully');
  }

  /// Enable or disable gesture recognition
  void setEnabled(bool enabled) {
    _isEnabled = enabled;
    if (!enabled) {
      _clearGesture();
    }
  }

  /// Process hand landmarks and detect gestures
  ///
  /// Parameters:
  /// - landmarks: List of hand landmark positions (21 points from MediaPipe Hands)
  /// - frameTime: Current frame timestamp for temporal analysis
  ///
  /// Returns: Detected gesture type or null
  GestureType? processHandLandmarks(
    List<HandLandmark> landmarks,
    DateTime frameTime,
  ) {
    if (!_isInitialized || !_isEnabled || landmarks.length != 21) {
      return null;
    }

    // Detect which gesture pattern matches current hand position
    final gesture = _detectGesturePattern(landmarks);
    final confidence = _calculateConfidence(landmarks, gesture);

    // Update current gesture state
    if (gesture != null && confidence >= confidenceThreshold) {
      if (_currentGesture != gesture) {
        // New gesture detected
        _currentGesture = gesture;
        _gestureStartTime = frameTime;
        _isGestureConfirmed = false;
        _currentConfidence = confidence;

        // Notify detection
        _updateGestureFeedback(gesture, confidence, landmarks);
        onGestureDetected?.call(gesture, confidence);
      } else {
        // Same gesture, check for confirmation
        _currentConfidence = confidence;

        if (!_isGestureConfirmed && _gestureStartTime != null) {
          final holdDuration = frameTime.difference(_gestureStartTime!);
          if (holdDuration >= GestureRecognitionService.holdDuration) {
            _confirmGesture(gesture, landmarks);
          }
        }
      }
    } else {
      _clearGesture();
    }

    return _currentGesture;
  }

  /// Detect which gesture pattern matches the current hand position
  GestureType? _detectGesturePattern(List<HandLandmark> landmarks) {
    // Calculate key finger states
    final thumbExtended = _isThumbExtended(landmarks);
    final indexExtended = _isIndexExtended(landmarks);
    final middleExtended = _isMiddleExtended(landmarks);
    final ringExtended = _isRingExtended(landmarks);
    final pinkyExtended = _isPinkyExtended(landmarks);

    // Count extended fingers
    final extendedCount = [
      thumbExtended,
      indexExtended,
      middleExtended,
      ringExtended,
      pinkyExtended,
    ].where((e) => e).length;

    // Detect specific gestures based on finger patterns

    // Peace Sign: Index and middle extended, others curled
    if (indexExtended &&
        middleExtended &&
        !ringExtended &&
        !pinkyExtended &&
        !thumbExtended) {
      return GestureType.peaceSign;
    }

    // Thumbs Up: Only thumb extended
    if (thumbExtended &&
        !indexExtended &&
        !middleExtended &&
        !ringExtended &&
        !pinkyExtended) {
      return GestureType.thumbsUp;
    }

    // Double Thumbs Up: Both thumbs extended with both hands
    // (This would require processing two hand landmarks)
    if (thumbExtended && extendedCount == 1) {
      return GestureType.doubleThumbsUp;
    }

    // Open Palm: All fingers extended
    if (extendedCount >= 4) {
      return GestureType.openPalm;
    }

    // Pointing Index: Only index extended
    if (indexExtended && !middleExtended && !ringExtended && !pinkyExtended) {
      return GestureType.pointingIndex;
    }

    // Arms Crossed: Detected by pose estimation (handled separately)
    // This is placeholder for the pose-based detection

    return null;
  }

  /// Check if thumb is extended
  bool _isThumbExtended(List<HandLandmark> landmarks) {
    final thumbTip = landmarks[4];
    final thumbIP = landmarks[3];
    final indexMCP = landmarks[5];

    // Thumb is extended if tip is away from index finger
    final tipToIndex = _distance(thumbTip, indexMCP);
    final ipToIndex = _distance(thumbIP, indexMCP);

    return tipToIndex > ipToIndex * 1.2;
  }

  /// Check if index finger is extended
  bool _isIndexExtended(List<HandLandmark> landmarks) {
    final indexTip = landmarks[8];
    final indexPIP = landmarks[6];
    final indexMCP = landmarks[5];

    // Index is extended if tip is above PIP joint
    return indexTip.y < indexPIP.y && indexTip.y < indexMCP.y;
  }

  /// Check if middle finger is extended
  bool _isMiddleExtended(List<HandLandmark> landmarks) {
    final middleTip = landmarks[12];
    final middlePIP = landmarks[10];
    final middleMCP = landmarks[9];

    return middleTip.y < middlePIP.y && middleTip.y < middleMCP.y;
  }

  /// Check if ring finger is extended
  bool _isRingExtended(List<HandLandmark> landmarks) {
    final ringTip = landmarks[16];
    final ringPIP = landmarks[14];
    final ringMCP = landmarks[13];

    return ringTip.y < ringPIP.y && ringTip.y < ringMCP.y;
  }

  /// Check if pinky is extended
  bool _isPinkyExtended(List<HandLandmark> landmarks) {
    final pinkyTip = landmarks[20];
    final pinkyPIP = landmarks[18];
    final pinkyMCP = landmarks[17];

    return pinkyTip.y < pinkyPIP.y && pinkyTip.y < pinkyMCP.y;
  }

  /// Calculate distance between two landmarks
  double _distance(HandLandmark a, HandLandmark b) {
    return sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));
  }

  /// Calculate confidence score for detected gesture
  double _calculateConfidence(
    List<HandLandmark> landmarks,
    GestureType? gesture,
  ) {
    if (gesture == null) return 0.0;

    // Base confidence from finger extension clarity
    double baseConfidence = 0.5;

    // Add confidence for each correctly positioned finger
    switch (gesture) {
      case GestureType.peaceSign:
        if (_isIndexExtended(landmarks)) baseConfidence += 0.2;
        if (_isMiddleExtended(landmarks)) baseConfidence += 0.2;
        if (!_isRingExtended(landmarks)) baseConfidence += 0.05;
        if (!_isPinkyExtended(landmarks)) baseConfidence += 0.05;
        break;

      case GestureType.thumbsUp:
        if (_isThumbExtended(landmarks)) baseConfidence += 0.4;
        if (!_isIndexExtended(landmarks)) baseConfidence += 0.1;
        break;

      case GestureType.openPalm:
        baseConfidence = 0.7; // Start higher for open palm
        if (_isIndexExtended(landmarks)) baseConfidence += 0.05;
        if (_isMiddleExtended(landmarks)) baseConfidence += 0.05;
        if (_isRingExtended(landmarks)) baseConfidence += 0.05;
        if (_isPinkyExtended(landmarks)) baseConfidence += 0.05;
        break;

      case GestureType.pointingIndex:
        if (_isIndexExtended(landmarks)) baseConfidence += 0.4;
        if (!_isMiddleExtended(landmarks)) baseConfidence += 0.1;
        break;

      default:
        break;
    }

    return baseConfidence.clamp(0.0, 1.0);
  }

  /// Confirm a gesture and trigger its action
  void _confirmGesture(GestureType gesture, List<HandLandmark> landmarks) {
    // Check cooldown
    if (_lastGestureTime != null &&
        DateTime.now().difference(_lastGestureTime!) < cooldownDuration &&
        _lastRecognizedGesture == gesture) {
      return;
    }

    _isGestureConfirmed = true;
    _lastGestureTime = DateTime.now();
    _lastRecognizedGesture = gesture;

    // Provide haptic feedback
    HapticFeedback.mediumImpact();

    // Execute gesture action
    _executeGestureAction(gesture, landmarks);

    // Notify callback
    onGestureConfirmed?.call(gesture);
  }

  /// Execute the action associated with a gesture
  void _executeGestureAction(
    GestureType gesture,
    List<HandLandmark> landmarks,
  ) {
    switch (gesture) {
      case GestureType.peaceSign:
        // Toggle recording
        _appStore.showCoaching('Recording toggled', 'success');
        debugPrint('Gesture: Peace Sign - Toggle Recording');
        break;

      case GestureType.thumbsUp:
        // Take photo
        _appStore.showCoaching('Photo captured', 'success');
        debugPrint('Gesture: Thumbs Up - Take Photo');
        break;

      case GestureType.openPalm:
        // Pause stream
        _appStore.showCoaching('Stream paused', 'info');
        debugPrint('Gesture: Open Palm - Pause Stream');
        break;

      case GestureType.armsCrossed:
        // Cut to black
        _appStore.showCoaching('Cut to black', 'warning');
        debugPrint('Gesture: Arms Crossed - Cut to Black');
        break;

      case GestureType.pointingIndex:
        // Zoom highlight
        _appStore.showCoaching('Zoom highlight', 'info');
        debugPrint('Gesture: Pointing Index - Zoom Highlight');
        break;

      case GestureType.doubleThumbsUp:
        // Trigger reactions
        _appStore.showCoaching('Reactions triggered!', 'success');
        debugPrint('Gesture: Double Thumbs Up - Trigger Reactions');
        break;
    }
  }

  /// Update gesture feedback in the app store
  void _updateGestureFeedback(
    GestureType gesture,
    double confidence,
    List<HandLandmark> landmarks,
  ) {
    // Calculate center position of hand
    double centerX = 0.5;
    double centerY = 0.5;

    if (landmarks.isNotEmpty) {
      double sumX = 0, sumY = 0;
      for (final lm in landmarks) {
        sumX += lm.x;
        sumY += lm.y;
      }
      centerX = sumX / landmarks.length;
      centerY = sumY / landmarks.length;
    }

    _appStore.updateGestureFeedback(
      detected: true,
      gesture: gesture,
      confidence: confidence,
      x: centerX,
      y: centerY,
    );
  }

  /// Clear current gesture detection
  void _clearGesture() {
    if (_currentGesture != null) {
      _currentGesture = null;
      _currentConfidence = 0.0;
      _gestureStartTime = null;
      _isGestureConfirmed = false;

      _appStore.updateGestureFeedback(
        detected: false,
        gesture: null,
        confidence: 0.0,
        x: null,
        y: null,
      );

      onGestureCleared?.call();
    }
  }

  /// Dispose of resources
  void dispose() {
    _isInitialized = false;
    _isEnabled = false;
    _clearGesture();
  }
}

/// Hand landmark model (MediaPipe Hands format)
class HandLandmark {
  final int index;
  final double x;
  final double y;
  final double z;

  HandLandmark({
    required this.index,
    required this.x,
    required this.y,
    required this.z,
  });

  /// Create from normalized coordinates
  factory HandLandmark.fromNormalized({
    required int index,
    required double x,
    required double y,
    double z = 0.0,
  }) {
    return HandLandmark(index: index, x: x, y: y, z: z);
  }

  @override
  String toString() => 'HandLandmark($index: $x, $y, $z)';
}

/// Mock hand landmark generator for testing
class MockHandLandmarks {
  static List<HandLandmark> generatePeaceSign() {
    return [
      HandLandmark(index: 0, x: 0.5, y: 0.5, z: 0),
      HandLandmark(index: 1, x: 0.48, y: 0.48, z: 0),
      HandLandmark(index: 2, x: 0.47, y: 0.45, z: 0),
      HandLandmark(index: 3, x: 0.46, y: 0.42, z: 0),
      HandLandmark(index: 4, x: 0.45, y: 0.40, z: 0), // Thumb tip
      HandLandmark(index: 5, x: 0.42, y: 0.38, z: 0), // Index MCP
      HandLandmark(index: 6, x: 0.42, y: 0.32, z: 0), // Index PIP
      HandLandmark(index: 7, x: 0.42, y: 0.26, z: 0), // Index DIP
      HandLandmark(index: 8, x: 0.42, y: 0.20, z: 0), // Index tip (extended)
      HandLandmark(index: 9, x: 0.50, y: 0.38, z: 0), // Middle MCP
      HandLandmark(index: 10, x: 0.50, y: 0.32, z: 0), // Middle PIP
      HandLandmark(index: 11, x: 0.50, y: 0.26, z: 0), // Middle DIP
      HandLandmark(index: 12, x: 0.50, y: 0.20, z: 0), // Middle tip (extended)
      HandLandmark(index: 13, x: 0.58, y: 0.38, z: 0), // Ring MCP
      HandLandmark(index: 14, x: 0.58, y: 0.36, z: 0), // Ring PIP
      HandLandmark(index: 15, x: 0.58, y: 0.38, z: 0), // Ring DIP
      HandLandmark(index: 16, x: 0.58, y: 0.40, z: 0), // Ring tip (curled)
      HandLandmark(index: 17, x: 0.64, y: 0.40, z: 0), // Pinky MCP
      HandLandmark(index: 18, x: 0.64, y: 0.38, z: 0), // Pinky PIP
      HandLandmark(index: 19, x: 0.64, y: 0.40, z: 0), // Pinky DIP
      HandLandmark(index: 20, x: 0.64, y: 0.42, z: 0), // Pinky tip (curled)
    ];
  }

  static List<HandLandmark> generateThumbsUp() {
    return List.generate(21, (index) {
      if (index == 4) return HandLandmark(index: 4, x: 0.40, y: 0.30, z: 0);
      if (index == 3) return HandLandmark(index: 3, x: 0.42, y: 0.35, z: 0);
      return HandLandmark(
        index: index,
        x: 0.5 + (index % 5) * 0.02,
        y: 0.4 + (index ~/ 5) * 0.15,
        z: 0,
      );
    });
  }

  static List<HandLandmark> generateOpenPalm() {
    return List.generate(21, (index) {
      final fingerIndex = index ~/ 4;
      final jointIndex = index % 4;
      if (fingerIndex < 4) {
        return HandLandmark(
          index: index,
          x: 0.4 + fingerIndex * 0.05,
          y: 0.3 - jointIndex * 0.1,
          z: 0,
        );
      }
      return HandLandmark(index: index, x: 0.5, y: 0.5, z: 0);
    });
  }
}
