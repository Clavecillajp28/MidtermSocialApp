// ─────────────────────────────────────────────────────────────
// lib/models/circle_request_model.dart
//
// Represents a pending circle request from one user to another.
// Stored under: Firestore → circle_requests/{docId}
//
// Firestore document structure:
//   fromUid    : String  — sender's UID
//   toUid      : String  — receiver's UID
//   fromUsername: String — sender's username (denormalised for display)
//   fromPhotoUrl: String — sender's photo URL (denormalised)
//   status     : String  — 'pending' | 'accepted' | 'rejected'
//   createdAt  : Timestamp
// ─────────────────────────────────────────────────────────────

import 'package:cloud_firestore/cloud_firestore.dart';

class CircleRequestModel {
  final String   id;
  final String   fromUid;
  final String   toUid;
  final String   fromUsername;
  final String   fromPhotoUrl;
  final String   status;      // 'pending' | 'accepted' | 'rejected'
  final DateTime createdAt;

  const CircleRequestModel({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.fromUsername,
    required this.fromPhotoUrl,
    required this.status,
    required this.createdAt,
  });

  factory CircleRequestModel.fromMap(Map<String, dynamic> map, String docId) {
    return CircleRequestModel(
      id:           docId,
      fromUid:      map['fromUid']      ?? '',
      toUid:        map['toUid']        ?? '',
      fromUsername: map['fromUsername'] ?? 'Unknown',
      fromPhotoUrl: map['fromPhotoUrl'] ?? '',
      status:       map['status']       ?? 'pending',
      createdAt:    (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fromUid':      fromUid,
      'toUid':        toUid,
      'fromUsername': fromUsername,
      'fromPhotoUrl': fromPhotoUrl,
      'status':       status,
      'createdAt':    FieldValue.serverTimestamp(),
    };
  }
}