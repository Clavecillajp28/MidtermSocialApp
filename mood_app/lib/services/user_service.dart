// ─────────────────────────────────────────────────────────────
// lib/services/user_service.dart
//
// Handles user profile reads, updates, circle management, and
// privacy settings.
// ─────────────────────────────────────────────────────────────

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class UserService {
  final _db   = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  CollectionReference get _users => _db.collection('users');

  // ─────────────────────────────────────────────────────────────
  // Current user stream (live updates)
  // ─────────────────────────────────────────────────────────────
  Stream<UserModel?> currentUserStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _users.doc(uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return UserModel.fromMap(snap.data() as Map<String, dynamic>, snap.id);
    });
  }

  // ─────────────────────────────────────────────────────────────
  // Fetch a single user by UID (one-time read)
  // ─────────────────────────────────────────────────────────────
  Future<UserModel?> fetchUser(String uid) async {
    final snap = await _users.doc(uid).get();
    if (!snap.exists) return null;
    return UserModel.fromMap(snap.data() as Map<String, dynamic>, snap.id);
  }

  // ─────────────────────────────────────────────────────────────
  // Stream a single user by UID (live)
  // ─────────────────────────────────────────────────────────────
  Stream<UserModel?> userStream(String uid) {
    return _users.doc(uid).snapshots().map((snap) {
      if (!snap.exists) return null;
      return UserModel.fromMap(snap.data() as Map<String, dynamic>, snap.id);
    });
  }

  // ─────────────────────────────────────────────────────────────
  // Search users by username prefix
  // ─────────────────────────────────────────────────────────────
  Future<List<UserModel>> searchUsers(String query) async {
    if (query.trim().isEmpty) return [];
    final lower = query.toLowerCase().trim();
    final snap  = await _users
        .where('username', isGreaterThanOrEqualTo: lower)
        .where('username', isLessThanOrEqualTo: '$lower\uf8ff')
        .limit(20)
        .get();
    return snap.docs
        .map((d) => UserModel.fromMap(d.data() as Map<String, dynamic>, d.id))
        .toList();
  }

  // ─────────────────────────────────────────────────────────────
  // Update profile (username, bio, photoUrl)
  // ─────────────────────────────────────────────────────────────
  Future<void> updateProfile({
    required String uid,
    String?         username,
    String?         bio,
    String?         photoUrl,
  }) async {
    final updates = <String, dynamic>{};
    if (username != null) updates['username'] = username;
    if (bio      != null) updates['bio']      = bio;
    if (photoUrl != null) updates['photoUrl'] = photoUrl;
    if (updates.isNotEmpty) await _users.doc(uid).update(updates);
  }

  // ─────────────────────────────────────────────────────────────
  // SPEC #4: Toggle private account
  // ─────────────────────────────────────────────────────────────
  Future<void> setPrivate(String uid, bool isPrivate) async {
    await _users.doc(uid).update({'isPrivate': isPrivate});
  }

  // ─────────────────────────────────────────────────────────────
  // SPEC #7: Add both users to each other's circle (bidirectional)
  // Called by CircleService.acceptRequest()
  // ─────────────────────────────────────────────────────────────
  Future<void> addToCircle(String myUid, String otherUid) async {
    final batch = _db.batch();
    batch.update(_users.doc(myUid), {
      'circle': FieldValue.arrayUnion([otherUid]),
    });
    batch.update(_users.doc(otherUid), {
      'circle': FieldValue.arrayUnion([myUid]),
    });
    await batch.commit();
  }

  // ─────────────────────────────────────────────────────────────
  // Remove from circle (one direction — used for unfriend)
  // ─────────────────────────────────────────────────────────────
  Future<void> removeFromCircle(String myUid, String otherUid) async {
    final batch = _db.batch();
    batch.update(_users.doc(myUid), {
      'circle': FieldValue.arrayRemove([otherUid]),
    });
    batch.update(_users.doc(otherUid), {
      'circle': FieldValue.arrayRemove([myUid]),
    });
    await batch.commit();
  }

  // ─────────────────────────────────────────────────────────────
  // Ensure user document exists on first login
  // ─────────────────────────────────────────────────────────────
  Future<void> ensureUserDoc({
    required String uid,
    required String email,
    String? username,
  }) async {
    final ref  = _users.doc(uid);
    final snap = await ref.get();
    if (!snap.exists) {
      final user = UserModel(
        uid:      uid,
        username: username ?? email.split('@').first,
        email:    email,
      );
      await ref.set(user.toMap());
    }
  }
}