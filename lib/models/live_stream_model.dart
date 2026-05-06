import 'package:cloud_firestore/cloud_firestore.dart';

/// ─── Stream Category ──────────────────────────────────────────────
enum StreamCategory { gaming, music, talk, creative, sports, other }

extension StreamCategoryX on StreamCategory {
  String get label {
    switch (this) {
      case StreamCategory.gaming:
        return 'Gaming';
      case StreamCategory.music:
        return 'Music';
      case StreamCategory.talk:
        return 'Talk';
      case StreamCategory.creative:
        return 'Creative';
      case StreamCategory.sports:
        return 'Sports';
      case StreamCategory.other:
        return 'Other';
    }
  }

  String get emoji {
    switch (this) {
      case StreamCategory.gaming:
        return '🎮';
      case StreamCategory.music:
        return '🎵';
      case StreamCategory.talk:
        return '💬';
      case StreamCategory.creative:
        return '🎨';
      case StreamCategory.sports:
        return '⚽';
      case StreamCategory.other:
        return '📺';
    }
  }

  static StreamCategory fromString(String s) => StreamCategory.values
      .firstWhere((e) => e.name == s, orElse: () => StreamCategory.other);
}

/// ─── Live Stream Model ────────────────────────────────────────────
class LiveStream {
  final String id;
  final String streamerId;
  final String streamerName;
  final String streamerUsername;
  final String? streamerAvatar;
  final String title;
  final StreamCategory category;
  final int viewerCount;
  final String? thumbnailUrl;
  final bool isLive;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? rtmpUrl; // RTMP stream URL (for real streaming)
  final String? playbackUrl; // HLS playback URL

  const LiveStream({
    required this.id,
    required this.streamerId,
    required this.streamerName,
    required this.streamerUsername,
    this.streamerAvatar,
    required this.title,
    required this.category,
    this.viewerCount = 0,
    this.thumbnailUrl,
    this.isLive = true,
    required this.startedAt,
    this.endedAt,
    this.rtmpUrl,
    this.playbackUrl,
  });

  factory LiveStream.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return LiveStream(
      id: doc.id,
      streamerId: d['streamerId'] ?? '',
      streamerName: d['streamerName'] ?? '',
      streamerUsername: d['streamerUsername'] ?? '',
      streamerAvatar: d['streamerAvatar'],
      title: d['title'] ?? '',
      category: StreamCategoryX.fromString(d['category'] ?? 'other'),
      viewerCount: d['viewerCount'] ?? 0,
      thumbnailUrl: d['thumbnailUrl'],
      isLive: d['isLive'] ?? false,
      startedAt: (d['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endedAt: (d['endedAt'] as Timestamp?)?.toDate(),
      rtmpUrl: d['rtmpUrl'],
      playbackUrl: d['playbackUrl'],
    );
  }

  Map<String, dynamic> toFirestore() => {
    'streamerId': streamerId,
    'streamerName': streamerName,
    'streamerUsername': streamerUsername,
    'streamerAvatar': streamerAvatar,
    'title': title,
    'category': category.name,
    'viewerCount': viewerCount,
    'thumbnailUrl': thumbnailUrl,
    'isLive': isLive,
    'startedAt': Timestamp.fromDate(startedAt),
    'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
    'rtmpUrl': rtmpUrl,
    'playbackUrl': playbackUrl,
  };

  LiveStream copyWith({
    int? viewerCount,
    bool? isLive,
    DateTime? endedAt,
    String? thumbnailUrl,
  }) => LiveStream(
    id: id,
    streamerId: streamerId,
    streamerName: streamerName,
    streamerUsername: streamerUsername,
    streamerAvatar: streamerAvatar,
    title: title,
    category: category,
    viewerCount: viewerCount ?? this.viewerCount,
    thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    isLive: isLive ?? this.isLive,
    startedAt: startedAt,
    endedAt: endedAt ?? this.endedAt,
    rtmpUrl: rtmpUrl,
    playbackUrl: playbackUrl,
  );
}

/// ─── Chat Message ─────────────────────────────────────────────────
class ChatMessage {
  final String id;
  final String userId;
  final String username;
  final String? avatarUrl;
  final String message;
  final DateTime timestamp;
  final bool isStreamer;

  const ChatMessage({
    required this.id,
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.message,
    required this.timestamp,
    this.isStreamer = false,
  });

  factory ChatMessage.fromMap(String id, Map<dynamic, dynamic> data) =>
      ChatMessage(
        id: id,
        userId: data['userId'] ?? '',
        username: data['username'] ?? '',
        avatarUrl: data['avatarUrl'],
        message: data['message'] ?? '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(data['timestamp'] ?? 0),
        isStreamer: data['isStreamer'] ?? false,
      );

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'username': username,
    'avatarUrl': avatarUrl,
    'message': message,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'isStreamer': isStreamer,
  };
}

/// ─── Stream Reaction ──────────────────────────────────────────────
class StreamReaction {
  final String emoji;
  final String userId;
  final DateTime timestamp;

  const StreamReaction({
    required this.emoji,
    required this.userId,
    required this.timestamp,
  });
}

/// ─── App Photo ────────────────────────────────────────────────────
class AppPhoto {
  final String id;
  final String userId;
  final String username;
  final String imageUrl; // URL Cloudinary HTTPS
  final String? cloudinaryPublicId; // Pour la suppression Cloudinary
  final String? caption;
  final DateTime createdAt;
  final bool savedToGallery;

  const AppPhoto({
    required this.id,
    required this.userId,
    required this.username,
    required this.imageUrl,
    this.cloudinaryPublicId,
    this.caption,
    required this.createdAt,
    this.savedToGallery = false,
  });

  factory AppPhoto.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return AppPhoto(
      id: doc.id,
      userId: d['userId'] ?? '',
      username: d['username'] ?? '',
      imageUrl: d['imageUrl'] ?? '',
      cloudinaryPublicId: d['cloudinaryPublicId'],
      caption: d['caption'],
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      savedToGallery: d['savedToGallery'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'username': username,
    'imageUrl': imageUrl,
    'cloudinaryPublicId': cloudinaryPublicId,
    'caption': caption,
    'createdAt': Timestamp.fromDate(createdAt),
    'savedToGallery': savedToGallery,
  };
}
