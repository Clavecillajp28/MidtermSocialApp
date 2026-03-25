// lib/services/post_service.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:uuid/uuid.dart';
import '../models/post_model.dart';
import 'notification_service.dart';

class PostService {
  final _db      = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  final _auth    = FirebaseAuth.instance;
  final _notif   = NotificationService();
  final _uuid    = const Uuid();

  CollectionReference get _posts => _db.collection('posts');

  // ─────────────────────────────────────────────────────────────
  // Feed Stream — all posts, client-side mood + circle filter
  // ─────────────────────────────────────────────────────────────
  Stream<List<PostModel>> feedStream({
    String?      moodFilter,
    required String myUid,
    List<String> myCircle = const [],
  }) {
    return _posts
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) {
      List<PostModel> posts = snap.docs
          .map((d) => PostModel.fromMap(d.data() as Map<String, dynamic>, d.id))
          .toList();

      posts = posts.where((p) {
        if (!p.circleOnly) return true;
        if (p.authorUid == myUid) return true;
        return myCircle.contains(p.authorUid);
      }).toList();

      if (moodFilter != null && moodFilter.isNotEmpty) {
        posts = posts
            .where((p) => p.mood.toLowerCase() == moodFilter.toLowerCase())
            .toList();
      }

      return posts;
    });
  }

  // ─────────────────────────────────────────────────────────────
  // User posts stream (for profile Posts tab — originals only)
  // ─────────────────────────────────────────────────────────────
  Stream<List<PostModel>> userPostsStream(String uid) {
    return _posts
        .where('authorUid', isEqualTo: uid)
        .where('isRepost', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) =>
        PostModel.fromMap(d.data() as Map<String, dynamic>, d.id))
        .toList());
  }

  // ─────────────────────────────────────────────────────────────
  // User reposts stream (for profile Reposts tab)
  // ─────────────────────────────────────────────────────────────
  Stream<List<PostModel>> userRepostsStream(String uid) {
    return _posts
        .where('authorUid', isEqualTo: uid)
        .where('isRepost', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) =>
        PostModel.fromMap(d.data() as Map<String, dynamic>, d.id))
        .toList());
  }

  // ─────────────────────────────────────────────────────────────
  // One-time fetch by postId (used by notification tap)
  // ─────────────────────────────────────────────────────────────
  Future<PostModel?> getPost(String postId) async {
    final snap = await _posts.doc(postId).get();
    if (!snap.exists) return null;
    return PostModel.fromMap(snap.data() as Map<String, dynamic>, snap.id);
  }

  // ─────────────────────────────────────────────────────────────
  // Create Post with optional image upload
  // ─────────────────────────────────────────────────────────────
  Future<void> createPost({
    required String authorUid,
    required String authorUsername,
    required String authorPhotoUrl,
    required String content,
    required String mood,
    bool            isAnonymous   = false,
    bool            autoDelete24h = false,
    bool            circleOnly    = false,
    File?           imageFile,
    Uint8List?      imageBytes,
    String?         imageFileName,
  }) async {
    String imageUrl = '';
    if (imageFile != null || imageBytes != null) {
      imageUrl = await _uploadImage(
        imageFile:     imageFile,
        imageBytes:    imageBytes,
        imageFileName: imageFileName ?? '${_uuid.v4()}.jpg',
        authorUid:     authorUid,
      );
    }

    final postId = _uuid.v4();
    final post = PostModel(
      id:             postId,
      authorUid:      isAnonymous ? 'anonymous' : authorUid,
      authorUsername: isAnonymous ? 'Anonymous' : authorUsername,
      authorPhotoUrl: isAnonymous ? '' : authorPhotoUrl,
      content:        content,
      mood:           mood,
      imageUrl:       imageUrl,
      isAnonymous:    isAnonymous,
      autoDelete24h:  autoDelete24h,
      circleOnly:     circleOnly,
      createdAt:      DateTime.now(),
    );

    await _posts.doc(postId).set(post.toMap());

    if (!isAnonymous) {
      await _db.collection('users').doc(authorUid).update({
        'postsCount': FieldValue.increment(1),
      });
    }

    if (autoDelete24h) _scheduleAutoDelete(postId);
  }

  // ─────────────────────────────────────────────────────────────
  // Image upload helper
  // ─────────────────────────────────────────────────────────────
  Future<String> _uploadImage({
    File?      imageFile,
    Uint8List? imageBytes,
    required String imageFileName,
    required String authorUid,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path      = 'posts/$authorUid/${timestamp}_$imageFileName';
    final ref       = _storage.ref(path);

    UploadTask task;
    if (kIsWeb && imageBytes != null) {
      task = ref.putData(imageBytes, SettableMetadata(contentType: 'image/jpeg'));
    } else if (imageFile != null) {
      task = ref.putFile(imageFile, SettableMetadata(contentType: 'image/jpeg'));
    } else {
      throw Exception('No image data provided');
    }

    final snapshot = await task;
    return await snapshot.ref.getDownloadURL();
  }

  // ─────────────────────────────────────────────────────────────
  // React (like/unlike)
  // ─────────────────────────────────────────────────────────────
  Future<void> reactToPost({
    required String postId,
    required String uid,
    required bool   alreadyReacted,
  }) async {
    final ref = _posts.doc(postId);

    if (alreadyReacted) {
      await ref.update({
        'reactedBy':  FieldValue.arrayRemove([uid]),
        'reactCount': FieldValue.increment(-1),
      });
    } else {
      await ref.update({
        'reactedBy':  FieldValue.arrayUnion([uid]),
        'reactCount': FieldValue.increment(1),
      });

      final postSnap = await ref.get();
      if (postSnap.exists) {
        final post = PostModel.fromMap(
            postSnap.data() as Map<String, dynamic>, postSnap.id);
        if (post.authorUid != uid && !post.isAnonymous) {
          await _notif.sendNotification(
            toUid:   post.authorUid,
            fromUid: uid,
            type:    'react',
            postId:  postId,
          );
        }
      }
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Repost — stores original author info for display.
  // FIX: A repost counts as 1 post → increments postsCount.
  // ─────────────────────────────────────────────────────────────
  Future<void> repost({
    required PostModel originalPost,
    required String    myUsername,
    required String    myPhotoUrl,
  }) async {
    final uid    = _auth.currentUser?.uid ?? '';
    final postId = _uuid.v4();

    // Determine the true original author (handles repost-of-repost)
    final origAuthorUid  = originalPost.isRepost
        ? originalPost.originalAuthorUid
        : originalPost.authorUid;
    final origAuthorName = originalPost.isRepost
        ? originalPost.originalAuthorUsername
        : originalPost.authorUsername;

    final repostModel = PostModel(
      id:                     postId,
      authorUid:              uid,
      authorUsername:         myUsername,
      authorPhotoUrl:         myPhotoUrl,
      content:                originalPost.content,
      mood:                   originalPost.mood,
      imageUrl:               originalPost.imageUrl,
      isRepost:               true,
      originalPostId:         originalPost.id,
      originalAuthorUid:      origAuthorUid,
      originalAuthorUsername: origAuthorName,
      createdAt:              DateTime.now(),
    );

    await _posts.doc(postId).set(repostModel.toMap());

    // Increment repostCount on the original post
    await _posts.doc(originalPost.id).update({
      'repostCount': FieldValue.increment(1),
    });

    // FIX: Repost counts as 1 post → increment postsCount so the
    // profile post counter stays accurate. Also track totalReposts
    // separately for analytics.
    await _db.collection('users').doc(uid).update({
      'postsCount':   FieldValue.increment(1),
      'totalReposts': FieldValue.increment(1),
    });

    if (origAuthorUid != uid && !originalPost.isAnonymous) {
      await _notif.sendNotification(
        toUid:   origAuthorUid,
        fromUid: uid,
        type:    'repost',
        postId:  originalPost.id,
      );
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Delete a post — owner can permanently delete.
  // FIX: Both original posts AND reposts decrement postsCount.
  //   Reposts also decrement repostCount on original + totalReposts.
  // ─────────────────────────────────────────────────────────────
  Future<void> deletePost(String postId, String authorUid) async {
    final snap = await _posts.doc(postId).get();
    if (!snap.exists) return;

    final data     = snap.data() as Map<String, dynamic>;
    final isRepost = data['isRepost'] == true;

    // Delete the post document
    await _posts.doc(postId).delete();

    if (isRepost) {
      // Decrement repostCount on the original post (if it still exists)
      final originalId = data['originalPostId'] as String? ?? '';
      if (originalId.isNotEmpty) {
        final origSnap = await _posts.doc(originalId).get();
        if (origSnap.exists) {
          await _posts.doc(originalId).update({
            'repostCount': FieldValue.increment(-1),
          });
        }
      }
      // Decrement both postsCount and totalReposts on the reposter
      await _db.collection('users').doc(authorUid).update({
        'postsCount':   FieldValue.increment(-1),
        'totalReposts': FieldValue.increment(-1),
      });
    } else {
      // Only original posts decrement postsCount
      await _db.collection('users').doc(authorUid).update({
        'postsCount': FieldValue.increment(-1),
      });
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Add a comment
  // ─────────────────────────────────────────────────────────────
  Future<void> addComment({
    required String postId,
    required String text,
    required String authorUsername,
    required String authorPhotoUrl,
    bool            isAnonymous = false,
    String          parentId    = '',
  }) async {
    final uid = _auth.currentUser?.uid ?? '';

    final commentData = {
      'authorUid':      isAnonymous ? 'anonymous' : uid,
      'authorUsername': isAnonymous ? 'Anonymous' : authorUsername,
      'authorPhotoUrl': isAnonymous ? '' : authorPhotoUrl,
      'text':           text,
      'isAnonymous':    isAnonymous,
      'parentId':       parentId,
      'reactedBy':      <String>[],
      'reactCount':     0,
      'replyCount':     0,
      'createdAt':      FieldValue.serverTimestamp(),
    };

    await _posts.doc(postId).collection('comments').add(commentData);
    await _posts.doc(postId).update({
      'commentCount': FieldValue.increment(1),
    });

    if (!isAnonymous && parentId.isEmpty) {
      final postSnap = await _posts.doc(postId).get();
      if (postSnap.exists) {
        final post = PostModel.fromMap(
            postSnap.data() as Map<String, dynamic>, postSnap.id);
        if (post.authorUid != uid && !post.isAnonymous) {
          await _notif.sendNotification(
            toUid:   post.authorUid,
            fromUid: uid,
            type:    'comment',
            postId:  postId,
          );
        }
      }
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Delete a comment
  // ─────────────────────────────────────────────────────────────
  Future<void> deleteComment({
    required String postId,
    required String commentId,
    String          parentId = '',
  }) async {
    await _posts.doc(postId).collection('comments').doc(commentId).delete();
    await _posts.doc(postId).update({
      'commentCount': FieldValue.increment(-1),
    });
  }

  // ─────────────────────────────────────────────────────────────
  // Auto-delete (client-side timer)
  // ─────────────────────────────────────────────────────────────
  void _scheduleAutoDelete(String postId) {
    Future.delayed(const Duration(hours: 24), () async {
      try { await _posts.doc(postId).delete(); } catch (_) {}
    });
  }
}