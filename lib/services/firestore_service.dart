import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart' hide Query;
import 'package:uuid/uuid.dart';
import '../models/live_stream_model.dart';
import '../models/user_model.dart';
import 'cloudinary_service.dart';

/// ─── Firestore Service ────────────────────────────────────────────
/// Stockage médias → Cloudinary  (photos, avatars, thumbnails)
/// Métadonnées     → Firestore   (URLs, profils, lives)
/// Chat / présence → Realtime Database
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;
  final CloudinaryService _cloud = CloudinaryService();
  final _uuid = const Uuid();

  // ─── LIVE STREAMS ──────────────────────────────────────────────

  Stream<List<LiveStream>> getLiveStreams({StreamCategory? category}) {
    Query<Map<String, dynamic>> query = _db
        .collection('live_streams')
        .where('isLive', isEqualTo: true);

    if (category != null) {
      query = query.where('category', isEqualTo: category.name);
    }

    return query.snapshots().map((snap) {
      final streams = snap.docs.map(LiveStream.fromFirestore).toList();
      streams.sort((a, b) {
        final diff = b.viewerCount.compareTo(a.viewerCount);
        return diff != 0 ? diff : b.startedAt.compareTo(a.startedAt);
      });
      return streams;
    });
  }

  Stream<LiveStream?> getStreamById(String streamId) {
    return _db
        .collection('live_streams')
        .doc(streamId)
        .snapshots()
        .map((doc) => doc.exists ? LiveStream.fromFirestore(doc) : null);
  }

  Future<LiveStream> startLiveStream({
    required AppUser user,
    required String title,
    required StreamCategory category,
    File? thumbnailFile,
  }) async {
    final id = _uuid.v4();

    String? thumbnailUrl;
    if (thumbnailFile != null) {
      try {
        final r = await _cloud.uploadStreamThumbnail(
          streamId: id,
          imageFile: thumbnailFile,
        );
        thumbnailUrl = r.secureUrl;
      } catch (e) {
        print('⚠️ Thumbnail upload failed: $e');
      }
    }

    final stream = LiveStream(
      id: id,
      streamerId: user.uid,
      streamerName: user.displayName,
      streamerUsername: user.username,
      streamerAvatar: user.avatarUrl,
      title: title,
      category: category,
      isLive: true,
      startedAt: DateTime.now(),
      thumbnailUrl: thumbnailUrl,
    );

    await _db.collection('live_streams').doc(id).set(stream.toFirestore());
    await _rtdb.ref('live_chats/$id').set({
      'streamId': id,
      'streamerId': user.uid,
      'createdAt': ServerValue.timestamp,
      'viewerCount': 0,
      'isActive': true,
    });
    await _db.collection('users').doc(user.uid).update({
      'totalStreams': FieldValue.increment(1),
    });

    return stream;
  }

  Future<void> endLiveStream(String streamId) async {
    await _db.collection('live_streams').doc(streamId).update({
      'isLive': false,
      'endedAt': Timestamp.now(),
    });
    await _rtdb.ref('live_chats/$streamId/isActive').set(false);
  }

  Future<void> updateViewerCount(String streamId, int count) async {
    await _db.collection('live_streams').doc(streamId).update({
      'viewerCount': count,
    });
  }

  // ─── REALTIME CHAT ─────────────────────────────────────────────

  Stream<List<ChatMessage>> getChatMessages(String streamId) {
    return _rtdb
        .ref('live_chats/$streamId/messages')
        .orderByChild('timestamp')
        .limitToLast(100)
        .onValue
        .map((event) {
          final data = event.snapshot.value as Map<dynamic, dynamic>?;
          if (data == null) return <ChatMessage>[];
          return data.entries
              .map((e) => ChatMessage.fromMap(e.key.toString(), e.value as Map))
              .toList()
            ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        });
  }

  Future<void> sendChatMessage({
    required String streamId,
    required ChatMessage message,
  }) async {
    final ref = _rtdb.ref('live_chats/$streamId/messages').push();
    await ref.set(message.toMap());
  }

  Stream<int> getViewerCountStream(String streamId) {
    return _rtdb
        .ref('live_chats/$streamId/viewerCount')
        .onValue
        .map((e) => (e.snapshot.value as int?) ?? 0);
  }

  Future<void> joinLive(String streamId, String userId) async {
    await _rtdb.ref('live_chats/$streamId/viewers/$userId').set(true);
    final snap = await _rtdb.ref('live_chats/$streamId/viewers').get();
    final count = (snap.value as Map?)?.length ?? 0;
    await _rtdb.ref('live_chats/$streamId/viewerCount').set(count);
    await updateViewerCount(streamId, count);
  }

  Future<void> leaveLive(String streamId, String userId) async {
    await _rtdb.ref('live_chats/$streamId/viewers/$userId').remove();
    final snap = await _rtdb.ref('live_chats/$streamId/viewers').get();
    final count = (snap.value as Map?)?.length ?? 0;
    await _rtdb.ref('live_chats/$streamId/viewerCount').set(count);
    await updateViewerCount(streamId, count);
  }

  // ─── PHOTOS  (Cloudinary + Firestore) ──────────────────────────

  /// Upload fichier → Cloudinary, métadonnées → Firestore
  Future<AppPhoto> uploadPhoto({
    required AppUser user,
    required File imageFile,
    String? caption,
  }) async {
    final photoId = _uuid.v4();

    final cloudResult = await _cloud.uploadUserPhoto(
      userId: user.uid,
      imageFile: imageFile,
      photoId: photoId,
    );

    final photo = AppPhoto(
      id: photoId,
      userId: user.uid,
      username: user.username,
      imageUrl: cloudResult.secureUrl,
      cloudinaryPublicId: cloudResult.publicId,
      caption: caption,
      createdAt: DateTime.now(),
    );

    await _db.collection('photos').doc(photoId).set(photo.toFirestore());
    return photo;
  }

  /// Upload depuis bytes (capture directe caméra / web)
  Future<AppPhoto> uploadPhotoFromBytes({
    required AppUser user,
    required Uint8List imageBytes,
    String? caption,
  }) async {
    final photoId = _uuid.v4();

    final cloudResult = await _cloud.uploadBytes(
      bytes: imageBytes,
      folder: 'streamvision/photos',
      publicId: '${user.uid}_$photoId',
      transformation: const CloudinaryTransformation(
        width: 1080,
        height: 1080,
        crop: 'limit',
        quality: 'auto',
        fetchFormat: 'auto',
      ),
    );

    final photo = AppPhoto(
      id: photoId,
      userId: user.uid,
      username: user.username,
      imageUrl: cloudResult.secureUrl,
      cloudinaryPublicId: cloudResult.publicId,
      caption: caption,
      createdAt: DateTime.now(),
    );

    await _db.collection('photos').doc(photoId).set(photo.toFirestore());
    return photo;
  }

  /// ─── NOUVEAU : Publier une photo depuis le ProfileScreen ────────
  /// Point d'entrée unique appelé par `_pickAndPublishPhoto()`.
  /// Accepte soit un [imageFile] (mobile) soit des [imageBytes] (web).
  Future<AppPhoto> publishPhoto({
    required String userId,
    File? imageFile,
    Uint8List? imageBytes,
    String? caption,
  }) async {
    assert(
      imageFile != null || imageBytes != null,
      'publishPhoto : imageFile ou imageBytes est requis.',
    );

    // Récupère le profil complet pour avoir username, etc.
    final userDoc = await _db.collection('users').doc(userId).get();
    final user = AppUser.fromFirestore(userDoc);

    if (imageBytes != null) {
      return uploadPhotoFromBytes(
        user: user,
        imageBytes: imageBytes,
        caption: caption,
      );
    } else {
      return uploadPhoto(user: user, imageFile: imageFile!, caption: caption);
    }
  }

  Stream<List<AppPhoto>> getUserPhotos(String userId) {
    return _db
        .collection('photos')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(AppPhoto.fromFirestore).toList());
  }

  /// Supprimer une photo de Cloudinary puis de Firestore
  Future<void> deletePhoto(AppPhoto photo) async {
    final publicId =
        photo.cloudinaryPublicId ??
        CloudinaryService.extractPublicId(photo.imageUrl);
    if (publicId != null) {
      try {
        await _cloud.deleteResource(publicId);
      } catch (e) {
        print('⚠️ Cloudinary delete failed: $e');
      }
    }
    await _db.collection('photos').doc(photo.id).delete();
  }

  // ─── PROFIL (Cloudinary + Firestore) ───────────────────────────

  /// Upload avatar → Cloudinary, URL → Firestore
  Future<String> uploadAvatar({
    required String userId,
    File? imageFile,
    Uint8List? imageBytes,
  }) async {
    final result = await _cloud.uploadAvatar(
      userId: userId,
      imageFile: imageFile,
      imageBytes: imageBytes,
    );
    await _db.collection('users').doc(userId).update({
      'avatarUrl': result.secureUrl,
    });
    return result.secureUrl;
  }

  Stream<AppUser?> getUserStream(String userId) {
    return _db
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) => doc.exists ? AppUser.fromFirestore(doc) : null);
  }
}
