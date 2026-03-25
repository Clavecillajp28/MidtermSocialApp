// ─────────────────────────────────────────────────────────────
// lib/services/notification_service.dart
//
// SPEC #8: Notification enhancements:
//   • deleteNotification() — removes a single notification
//   • Unread count stream  — drives the badge in bottom nav
//   • markRead()           — marks a single notification as read
//   • markAllRead()        — marks all as read
//   • sendNotification()   — writes a notification to Firestore
// ─────────────────────────────────────────────────────────────

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_model.dart';

class NotificationService {
  final _db   = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  CollectionReference _notifCollection(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  // ─────────────────────────────────────────────────────────────
  // Stream of all notifications for current user
  // ─────────────────────────────────────────────────────────────
  Stream<List<NotificationModel>> notificationStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);

    return _notifCollection(uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => NotificationModel.fromMap(
        d.data() as Map<String, dynamic>, d.id))
        .toList());
  }

  // ─────────────────────────────────────────────────────────────
  // SPEC #8: Unread count stream (drives bottom nav badge)
  // ─────────────────────────────────────────────────────────────
  Stream<int> unreadCountStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(0);

    return _notifCollection(uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  // ─────────────────────────────────────────────────────────────
  // Send a notification to a target user
  // ─────────────────────────────────────────────────────────────
  Future<void> sendNotification({
    required String toUid,
    required String fromUid,
    required String type,
    String          postId        = '',
    String?         customMessage,
  }) async {
    if (toUid == fromUid) return; // Don't notify yourself

    final notif = NotificationModel(
      id:            '',
      fromUid:       fromUid,
      type:          type,
      postId:        postId,
      isRead:        false,
      customMessage: customMessage,
      createdAt:     DateTime.now(),
    );

    await _notifCollection(toUid).add(notif.toMap());
  }

  // ─────────────────────────────────────────────────────────────
  // Mark a single notification as read
  // ─────────────────────────────────────────────────────────────
  Future<void> markRead(String notifId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _notifCollection(uid).doc(notifId).update({'isRead': true});
  }

  // ─────────────────────────────────────────────────────────────
  // Mark ALL notifications as read
  // ─────────────────────────────────────────────────────────────
  Future<void> markAllRead() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final snap = await _notifCollection(uid)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ─────────────────────────────────────────────────────────────
  // SPEC #8: Delete a single notification (swipe to remove)
  // ─────────────────────────────────────────────────────────────
  Future<void> deleteNotification(String notifId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _notifCollection(uid).doc(notifId).delete();
  }

  // ─────────────────────────────────────────────────────────────
  // Delete all notifications (clear all)
  // ─────────────────────────────────────────────────────────────
  Future<void> deleteAllNotifications() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final snap = await _notifCollection(uid).get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}