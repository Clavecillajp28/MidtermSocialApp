// ─────────────────────────────────────────────────────────────
// lib/models/post_model.dart
//
// CHANGES:
//   • Added originalAuthorUid / originalAuthorUsername fields.
//     These are written when a repost is created so the profile
//     Reposts tab can show "username reposted originalAuthor's post"
//     in a Threads-style header — without an extra Firestore read.
// ─────────────────────────────────────────────────────────────

import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String       id;
  final String       authorUid;
  final String       authorUsername;
  final String       authorPhotoUrl;
  final String       content;
  final String       mood;
  final String       imageUrl;
  final bool         isAnonymous;
  final bool         autoDelete24h;
  final bool         circleOnly;
  final DateTime     createdAt;
  final int          reactCount;
  final List<String> reactedBy;
  final int          commentCount;
  final int          repostCount;
  final bool         isRepost;
  final String       originalPostId;
  // NEW: denormalised original-author info for the repost header
  final String       originalAuthorUid;
  final String       originalAuthorUsername;

  const PostModel({
    required this.id,
    required this.authorUid,
    required this.authorUsername,
    required this.authorPhotoUrl,
    required this.content,
    required this.mood,
    required this.createdAt,
    this.imageUrl              = '',
    this.isAnonymous           = false,
    this.autoDelete24h         = false,
    this.circleOnly            = false,
    this.reactCount            = 0,
    this.reactedBy             = const [],
    this.commentCount          = 0,
    this.repostCount           = 0,
    this.isRepost              = false,
    this.originalPostId        = '',
    this.originalAuthorUid     = '',
    this.originalAuthorUsername = '',
  });

  factory PostModel.fromMap(Map<String, dynamic> map, String docId) {
    return PostModel(
      id:                    docId,
      authorUid:             map['authorUid']             ?? '',
      authorUsername:        map['authorUsername']        ?? 'Unknown',
      authorPhotoUrl:        map['authorPhotoUrl']        ?? '',
      content:               map['content']               ?? '',
      mood:                  map['mood']                  ?? 'Happy',
      imageUrl:              map['imageUrl']              ?? '',
      isAnonymous:           map['isAnonymous']           ?? false,
      autoDelete24h:         map['autoDelete24h']         ?? false,
      circleOnly:            map['circleOnly']            ?? false,
      reactCount:            map['reactCount']            ?? 0,
      reactedBy:             List<String>.from(map['reactedBy'] ?? []),
      commentCount:          map['commentCount']          ?? 0,
      repostCount:           map['repostCount']           ?? 0,
      isRepost:              map['isRepost']              ?? false,
      originalPostId:        map['originalPostId']        ?? '',
      originalAuthorUid:     map['originalAuthorUid']     ?? '',
      originalAuthorUsername: map['originalAuthorUsername'] ?? '',
      createdAt:
      (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorUid':             authorUid,
      'authorUsername':        authorUsername,
      'authorPhotoUrl':        authorPhotoUrl,
      'content':               content,
      'mood':                  mood,
      'imageUrl':              imageUrl,
      'isAnonymous':           isAnonymous,
      'autoDelete24h':         autoDelete24h,
      'circleOnly':            circleOnly,
      'reactCount':            reactCount,
      'reactedBy':             reactedBy,
      'commentCount':          commentCount,
      'repostCount':           repostCount,
      'isRepost':              isRepost,
      'originalPostId':        originalPostId,
      'originalAuthorUid':     originalAuthorUid,
      'originalAuthorUsername': originalAuthorUsername,
      'createdAt':             FieldValue.serverTimestamp(),
    };
  }
}

// ─────────────────────────────────────────────────────────────
// CommentModel — unchanged
// ─────────────────────────────────────────────────────────────
class CommentModel {
  final String       id;
  final String       authorUid;
  final String       authorUsername;
  final String       authorPhotoUrl;
  final String       text;
  final bool         isAnonymous;
  final DateTime     createdAt;
  final List<String> reactedBy;
  final int          reactCount;
  final String       parentId;
  final int          replyCount;

  const CommentModel({
    required this.id,
    required this.authorUid,
    required this.authorUsername,
    required this.authorPhotoUrl,
    required this.text,
    required this.createdAt,
    this.isAnonymous = false,
    this.reactedBy   = const [],
    this.reactCount  = 0,
    this.parentId    = '',
    this.replyCount  = 0,
  });

  factory CommentModel.fromMap(Map<String, dynamic> map, String docId) {
    return CommentModel(
      id:             docId,
      authorUid:      map['authorUid']      ?? '',
      authorUsername: map['authorUsername'] ?? 'Unknown',
      authorPhotoUrl: map['authorPhotoUrl'] ?? '',
      text:           map['text']           ?? '',
      isAnonymous:    map['isAnonymous']    ?? false,
      reactedBy:      List<String>.from(map['reactedBy'] ?? []),
      reactCount:     map['reactCount']     ?? 0,
      parentId:       map['parentId']       ?? '',
      replyCount:     map['replyCount']     ?? 0,
      createdAt:
      (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorUid':      authorUid,
      'authorUsername': authorUsername,
      'authorPhotoUrl': authorPhotoUrl,
      'text':           text,
      'isAnonymous':    isAnonymous,
      'reactedBy':      reactedBy,
      'reactCount':     reactCount,
      'parentId':       parentId,
      'replyCount':     replyCount,
      'createdAt':      FieldValue.serverTimestamp(),
    };
  }
}