// ─────────────────────────────────────────────────────────────
// lib/models/notification_model.dart
//
// CHANGES (spec #2, #5, #6):
//   • Added 'circle_request' type — someone wants to join your circle.
//   • Added 'circle_post'    type — someone in your circle posted.
//   • message getter updated for all new types.
//   • Added optional `message` override field for dynamic messages
//     (e.g. "Someone in your circle shared a mood ✨").
// ─────────────────────────────────────────────────────────────

import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String   id;
  final String   fromUid;      // UID of the user who triggered this
  final String   type;         // react | comment | repost | circle_request | circle_post
  final String   postId;       // Empty string if not post-related
  final bool     isRead;
  final DateTime createdAt;
  final String?  customMessage; // Optional override for the message

  const NotificationModel({
    required this.id,
    required this.fromUid,
    required this.type,
    required this.createdAt,
    this.postId       = '',
    this.isRead       = false,
    this.customMessage,
  });

  factory NotificationModel.fromMap(Map<String, dynamic> map, String docId) {
    return NotificationModel(
      id:            docId,
      fromUid:       map['fromUid']       ?? '',
      type:          map['type']          ?? '',
      postId:        map['postId']        ?? '',
      isRead:        map['isRead']        ?? false,
      customMessage: map['customMessage'] as String?,
      createdAt:
      (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fromUid':       fromUid,
      'type':          type,
      'postId':        postId,
      'isRead':        isRead,
      if (customMessage != null) 'customMessage': customMessage,
      'createdAt':     FieldValue.serverTimestamp(),
    };
  }

  /// Human-readable description used in the notification tile.
  String get message {
    if (customMessage != null && customMessage!.isNotEmpty) {
      return customMessage!;
    }
    switch (type) {
      case 'react':
        return 'liked your post ❤️';
      case 'comment':
        return 'commented on your post 💬';
      case 'repost':
        return 'reposted your post 🔁';
      case 'follow':
        return 'started following you 👥';
    // SPEC #2 — circle request system
      case 'circle_request':
        return 'sent you a circle request 🔗';
      case 'circle_accept':
        return 'accepted your circle request ✅';
    // SPEC #5 — circle post notification
      case 'circle_post':
        return 'shared a mood in your circle ✨';
      case 'comment_react':
        return 'liked your comment ❤️';
      case 'comment_reply':
        return 'replied to your comment 💬';
      default:
        return 'interacted with your content';
    }
  }
}