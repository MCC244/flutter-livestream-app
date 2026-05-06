import 'package:cloud_firestore/cloud_firestore.dart';

/// ─── User Model ───────────────────────────────────────────────────
class AppUser {
  final String uid;
  final String email;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String bio;
  final int followersCount;
  final int followingCount;
  final int totalStreams;
  final DateTime createdAt;
  final bool isVerified;

  const AppUser({
    required this.uid,
    required this.email,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.bio = '',
    this.followersCount = 0,
    this.followingCount = 0,
    this.totalStreams = 0,
    required this.createdAt,
    this.isVerified = false,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AppUser(
      uid: doc.id,
      email: data['email'] ?? '',
      username: data['username'] ?? '',
      displayName: data['displayName'] ?? '',
      avatarUrl: data['avatarUrl'],
      bio: data['bio'] ?? '',
      followersCount: data['followersCount'] ?? 0,
      followingCount: data['followingCount'] ?? 0,
      totalStreams: data['totalStreams'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isVerified: data['isVerified'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'email': email,
    'username': username,
    'displayName': displayName,
    'avatarUrl': avatarUrl,
    'bio': bio,
    'followersCount': followersCount,
    'followingCount': followingCount,
    'totalStreams': totalStreams,
    'createdAt': Timestamp.fromDate(createdAt),
    'isVerified': isVerified,
  };

  AppUser copyWith({
    String? displayName,
    String? avatarUrl,
    String? bio,
    int? followersCount,
    int? followingCount,
    int? totalStreams,
  }) => AppUser(
    uid: uid,
    email: email,
    username: username,
    displayName: displayName ?? this.displayName,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    bio: bio ?? this.bio,
    followersCount: followersCount ?? this.followersCount,
    followingCount: followingCount ?? this.followingCount,
    totalStreams: totalStreams ?? this.totalStreams,
    createdAt: createdAt,
    isVerified: isVerified,
  );
}
