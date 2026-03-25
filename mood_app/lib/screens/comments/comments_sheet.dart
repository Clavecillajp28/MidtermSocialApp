// ─────────────────────────────────────────────────────────────
// lib/screens/comments/comments_sheet.dart
//
// FIXES APPLIED:
//   1. "Error loading comments" — root cause is the compound
//      where('parentId')+orderBy query which requires a Firestore
//      composite index that doesn't exist.  Solution: query ONLY by
//      orderBy('createdAt') and filter parentId client-side.
//
//   2. Comments get a stable Firestore document ID. addComment() already
//      uses .add() which gives Firestore-generated IDs — that's correct.
//      The issue was the composite index. Fixed by removing the where clause.
//
//   3. Post owner can delete ANY comment on their post.
//      Comment owner can delete their own comment.
//
//   4. Anonymous comments show a grey avatar + "Anonymous" label.
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/post_model.dart';
import '../../services/post_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import 'package:timeago/timeago.dart' as timeago;

class CommentsSheet extends StatefulWidget {
  final PostModel post;
  const CommentsSheet({super.key, required this.post});

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _commentCtrl = TextEditingController();
  final _postService = PostService();
  final _userService = UserService();

  bool _sending     = false;
  bool _isAnonymous = false;

  // FIX 1: Only orderBy createdAt — no compound query, no missing index.
  // parentId filtering happens client-side below.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _commentsStream;

  @override
  void initState() {
    super.initState();
    _commentsStream = FirebaseFirestore.instance
        .collection('posts')
        .doc(widget.post.id)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _sending = true);
    FocusScope.of(context).unfocus();

    final uid  = FirebaseAuth.instance.currentUser?.uid ?? '';
    final user = await _userService.fetchUser(uid);

    await _postService.addComment(
      postId:         widget.post.id,
      text:           text,
      authorUsername: user?.username ?? 'Unknown',
      authorPhotoUrl: user?.photoUrl ?? '',
      isAnonymous:    _isAnonymous,
    );

    _commentCtrl.clear();
    if (mounted) {
      setState(() {
        _sending     = false;
        _isAnonymous = false;
      });
    }
  }

  Future<void> _deleteComment(CommentModel comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete comment'),
        content: const Text('Are you sure you want to delete this comment?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child:
              const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      await _postService.deleteComment(
        postId:    widget.post.id,
        commentId: comment.id,
        parentId:  comment.parentId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad  = MediaQuery.of(context).viewInsets.bottom;
    final textCol    = AppTheme.adaptiveText(context);
    final subCol     = AppTheme.adaptiveSubText(context);
    final inputBg    = AppTheme.adaptiveInputFill(context);
    final borderC    = AppTheme.adaptiveBorder(context);
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    // FIX 3: Post owner can also delete any comment
    final isPostOwner = widget.post.authorUid == currentUid;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPad),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          children: [
            // ── Handle bar ──────────────────────────────────────
            const SizedBox(height: 12),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: borderC,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Comments',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: textCol),
            ),
            Divider(color: borderC),

            // ── Comment list ────────────────────────────────────
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _commentsStream,
                builder: (context, snap) {
                  // Show spinner while waiting for first data
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // FIX 1: Show the actual Firestore error in debug;
                  // show friendly message to user.
                  if (snap.hasError) {
                    debugPrint('Comments stream error: ${snap.error}');
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, color: subCol, size: 32),
                          const SizedBox(height: 8),
                          Text('Could not load comments.',
                              style: TextStyle(color: subCol)),
                          const SizedBox(height: 4),
                          Text('Pull down to retry.',
                              style: TextStyle(
                                  color: subCol, fontSize: 12)),
                        ],
                      ),
                    );
                  }

                  final docs = snap.data?.docs ?? [];

                  // FIX 1: Client-side filter — top-level comments only
                  final comments = docs
                      .map((d) => CommentModel.fromMap(d.data(), d.id))
                      .where((c) => c.parentId.isEmpty)
                      .toList();

                  if (comments.isEmpty) {
                    return Center(
                      child: Text('No comments yet. Be the first!',
                          style: TextStyle(color: subCol)),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: comments.length,
                    itemBuilder: (_, i) {
                      final c            = comments[i];
                      final displayName  = c.isAnonymous ? 'Anonymous' : c.authorUsername;
                      final displayPhoto = c.isAnonymous ? '' : c.authorPhotoUrl;
                      // FIX 3: Both comment owner AND post owner can delete
                      final canDelete = c.authorUid == currentUid || isPostOwner;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            c.isAnonymous
                                ? CircleAvatar(
                              radius: 16,
                              backgroundColor: subCol.withOpacity(0.2),
                              child: Icon(Icons.person_outline,
                                  size: 16, color: subCol),
                            )
                                : UserAvatar(
                              photoUrl: displayPhoto,
                              username: displayName,
                              radius: 16,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        displayName,
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                            color: textCol),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        timeago.format(c.createdAt),
                                        style: TextStyle(
                                            fontSize: 11, color: subCol),
                                      ),
                                      const Spacer(),
                                      if (canDelete)
                                        GestureDetector(
                                          onTap: () => _deleteComment(c),
                                          child: Icon(Icons.delete_outline,
                                              size: 16, color: subCol),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    c.text,
                                    style: TextStyle(
                                        fontSize: 13, color: textCol),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // ── Anonymous toggle + input ────────────────────────
            Divider(height: 1, color: borderC),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.person_outline, size: 16, color: subCol),
                      const SizedBox(width: 6),
                      Text('Comment anonymously',
                          style: TextStyle(fontSize: 12, color: subCol)),
                      const Spacer(),
                      Transform.scale(
                        scale: 0.85,
                        child: Switch(
                          value:           _isAnonymous,
                          onChanged: (v) =>
                              setState(() => _isAnonymous = v),
                          activeColor:     AppTheme.primaryStart,
                          activeTrackColor:
                          AppTheme.primaryStart.withOpacity(0.3),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentCtrl,
                          style: TextStyle(color: textCol, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: _isAnonymous
                                ? 'Comment anonymously...'
                                : 'Write a comment...',
                            hintStyle:
                            TextStyle(color: subCol, fontSize: 13),
                            filled: true,
                            fillColor: inputBg,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _sending ? null : _submitComment,
                        child: Container(
                          width: 44, height: 44,
                          decoration: const BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            shape: BoxShape.circle,
                          ),
                          child: _sending
                              ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white),
                          )
                              : const Icon(Icons.send,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}