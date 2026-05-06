import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

/// ─── Auth Service ────────────────────────────────────────────────
/// Gère l'authentification Firebase (register, login, logout).
/// Aucune référence à Firebase Storage — les avatars passent par Cloudinary.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // ─── Register ────────────────────────────────────────────────

  Future<AppUser> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    try {
      final cleanEmail = email.trim();
      final cleanPassword = password.trim();
      final cleanUsername = username.trim().toLowerCase();
      final cleanDisplayName = displayName.trim();

      // Vérifier unicité du username AVANT de créer le compte
      final usernameQuery = await _db
          .collection('users')
          .where('username', isEqualTo: cleanUsername)
          .limit(1)
          .get();

      if (usernameQuery.docs.isNotEmpty) {
        throw FirebaseAuthException(
          code: 'username-already-in-use',
          message: "Ce nom d'utilisateur est déjà pris.",
        );
      }

      // Créer le compte Firebase Auth
      final credential = await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: cleanPassword,
      );

      final user = credential.user;
      if (user == null) throw Exception('Création utilisateur échouée');

      await user.updateDisplayName(cleanDisplayName);

      // Créer le profil Firestore
      final appUser = AppUser(
        uid: user.uid,
        email: cleanEmail,
        username: cleanUsername,
        displayName: cleanDisplayName,
        createdAt: DateTime.now(),
      );

      await _db.collection('users').doc(user.uid).set(appUser.toFirestore());
      return appUser;
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      print('🔥 UNKNOWN REGISTER ERROR: $e');
      rethrow;
    }
  }

  // ─── Login ───────────────────────────────────────────────────

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final doc = await _db.collection('users').doc(credential.user!.uid).get();
      if (!doc.exists) throw Exception('Profil utilisateur introuvable.');

      return AppUser.fromFirestore(doc);
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // ─── Logout ──────────────────────────────────────────────────

  Future<void> logout() async => _auth.signOut();

  // ─── Get Profile ─────────────────────────────────────────────

  Future<AppUser?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  // ─── Update Profile ──────────────────────────────────────────

  Future<void> updateProfile({
    required String uid,
    String? displayName,
    String? bio,
    String? avatarUrl, // URL Cloudinary stockée dans Firestore
  }) async {
    final updates = <String, dynamic>{};
    if (displayName != null) updates['displayName'] = displayName;
    if (bio != null) updates['bio'] = bio;
    if (avatarUrl != null) updates['avatarUrl'] = avatarUrl;

    if (updates.isNotEmpty) {
      await _db.collection('users').doc(uid).update(updates);
    }

    if (displayName != null) {
      await _auth.currentUser?.updateDisplayName(displayName);
    }
  }

  // ─── Reset Password ──────────────────────────────────────────

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // ─── Stream utilisateur courant ──────────────────────────────

  Stream<AppUser?> currentUserStream() {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user == null) return null;
      final doc = await _db.collection('users').doc(user.uid).get();
      if (!doc.exists) return null;
      return AppUser.fromFirestore(doc);
    });
  }
}
