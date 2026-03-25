// ─────────────────────────────────────────────────────────────
// lib/services/circle_service.dart
//
// Handles the full circle (friend) request lifecycle:
//   • sendRequest()              — creates a pending circle_requests doc
//   • acceptRequest()            — batch-writes both users into each other's circle
//   • rejectRequest()            — deletes the request doc
//   • pendingRequestsStream()    — live list of incoming pending requests
//   • pendingRequestCountStream()— just the count (badge use)
//   • removeFromCircle()         — bidirectional un-circle
//   • fetchCircle()              — one-shot fetch of a user's circle UID list
// ─────────────────────────────────────────────────────────────

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/circle_request_model.dart';
import 'notification_service.dart';

class CircleService {
  final _db    = FirebaseFirestore.instance;
  final _auth  = FirebaseAuth.instance;
  final _notif = NotificationService();

  CollectionReference get _requests => _db.collection('circle_requests');
  CollectionReference get _users    => _db.collection('users');

  // ─────────────────────────────────────────────────────────────
  // Send a circle request from the current user to [toUid].
  // Also sends a notification to the target user.
  // ─────────────────────────────────────────────────────────────
  Future<void> sendRequest({
    required String toUid,
    required String fromUsername,
    required String fromPhotoUrl,
  }) async {
    final fromUid = _auth.currentUser?.uid;
    if (fromUid == null || fromUid == toUid) return;

    // Avoid duplicate pending requests
    final existing = await _requests
        .where('fromUid', isEqualTo: fromUid)
        .where('toUid',   isEqualTo: toUid)
        .where('status',  isEqualTo: 'pending')
        .get();
    if (existing.docs.isNotEmpty) return; // already sent

    final req = CircleRequestModel(
      id:           '',
      fromUid:      fromUid,
      toUid:        toUid,
      fromUsername: fromUsername,
      fromPhotoUrl: fromPhotoUrl,
      status:       'pending',
      createdAt:    DateTime.now(),
    );

    await _requests.add(req.toMap());

    // Notify the target user
    await _notif.sendNotification(
      toUid:   toUid,
      fromUid: fromUid,
      type:    'circle_request',
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Accept a pending request.
  // Uses a Firestore batch to:
  //   1. Mark request as 'accepted'
  //   2. Add both users to each other's circle arrays
  //   3. Send an acceptance notification back to the requester
  // ─────────────────────────────────────────────────────────────
  Future<void> acceptRequest(CircleRequestModel request) async {
    final myUid = _auth.currentUser?.uid;
    if (myUid == null) return;

    final batch = _db.batch();

    // 1. Update request status
    batch.update(_requests.doc(request.id), {'status': 'accepted'});

    // 2. Bidirectional circle add
    batch.update(_users.doc(myUid), {
      'circle': FieldValue.arrayUnion([request.fromUid]),
    });
    batch.update(_users.doc(request.fromUid), {
      'circle': FieldValue.arrayUnion([myUid]),
    });

    await batch.commit();

    // 3. Notify the original sender that their request was accepted
    await _notif.sendNotification(
      toUid:   request.fromUid,
      fromUid: myUid,
      type:    'circle_accept',
    );
  }

  // ─────────────────────────────────────────────────────────────
  // Reject a pending request — simply deletes the doc.
  // ─────────────────────────────────────────────────────────────
  Future<void> rejectRequest(CircleRequestModel request) async {
    await _requests.doc(request.id).delete();
  }

  // ─────────────────────────────────────────────────────────────
  // Live stream of all PENDING incoming requests for the current user.
  // Used by the Requests tab in NotificationsScreen.
  // ─────────────────────────────────────────────────────────────
  Stream<List<CircleRequestModel>> pendingRequestsStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);

    return _requests
        .where('toUid',  isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => CircleRequestModel.fromMap(
        d.data() as Map<String, dynamic>, d.id))
        .toList());
  }

  // ─────────────────────────────────────────────────────────────
  // Count stream — drives the badge on the Requests tab.
  // ─────────────────────────────────────────────────────────────
  Stream<int> pendingRequestCountStream() {
    return pendingRequestsStream().map((list) => list.length);
  }

  // ─────────────────────────────────────────────────────────────
  // Remove both users from each other's circle (bidirectional unfriend).
  // Called from search_screen.dart with two arguments.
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
  // One-shot fetch of a user's circle UID list.
  // Used by UserService references in search_screen and profile_screen.
  // ─────────────────────────────────────────────────────────────
  Future<List<String>> fetchCircle(String uid) async {
    final snap = await _users.doc(uid).get();
    if (!snap.exists) return [];
    final data = snap.data() as Map<String, dynamic>;
    return List<String>.from(data['circle'] ?? []);
  }

  // ─────────────────────────────────────────────────────────────
  // Check whether a pending request already exists between two users
  // (in either direction).  Useful for showing a "Pending" state in UI.
  // ─────────────────────────────────────────────────────────────
  Future<bool> hasPendingRequest({
    required String fromUid,
    required String toUid,
  }) async {
    final snap = await _requests
        .where('fromUid', isEqualTo: fromUid)
        .where('toUid',   isEqualTo: toUid)
        .where('status',  isEqualTo: 'pending')
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  // ─────────────────────────────────────────────────────────────
  // Returns the circle status between [fromUid] and [toUid]:
  //   'circle'       — already in each other's circles
  //   'pending_sent' — fromUid already sent a request to toUid
  //   'none'         — no relationship
  //
  // Used by _CircleButton in profile_screen.dart.
  // ─────────────────────────────────────────────────────────────
  Future<String> requestStatus(String fromUid, String toUid) async {
    // Check if they are in each other's circle
    final userSnap = await _users.doc(fromUid).get();
    if (userSnap.exists) {
      final data   = userSnap.data() as Map<String, dynamic>;
      final circle = List<String>.from(data['circle'] ?? []);
      if (circle.contains(toUid)) return 'circle';
    }

    // Check for a pending sent request
    final pending = await _requests
        .where('fromUid', isEqualTo: fromUid)
        .where('toUid',   isEqualTo: toUid)
        .where('status',  isEqualTo: 'pending')
        .limit(1)
        .get();
    if (pending.docs.isNotEmpty) return 'pending_sent';

    return 'none';
  }

  // ─────────────────────────────────────────────────────────────
  // Cancel / withdraw a previously sent request.
  // ─────────────────────────────────────────────────────────────
  Future<void> cancelRequest(String toUid) async {
    final fromUid = _auth.currentUser?.uid;
    if (fromUid == null) return;

    final snap = await _requests
        .where('fromUid', isEqualTo: fromUid)
        .where('toUid',   isEqualTo: toUid)
        .where('status',  isEqualTo: 'pending')
        .get();

    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}