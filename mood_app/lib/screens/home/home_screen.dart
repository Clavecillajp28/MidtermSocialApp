// lib/screens/home/home_screen.dart
//
// FIXES:
//   1. Delete own posts directly from the feed (3-dot menu on your own posts).
//   2. Tapping an author name / avatar navigates to their ProfileScreen.
//      NOTE: PostCard must accept an `onAuthorTap` callback — see app_widgets.dart.
//   3. Burger menu stays on the right of the AppBar.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/post_model.dart';
import '../../models/user_model.dart';
import '../../services/post_service.dart';
import '../../services/user_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../comments/comments_sheet.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedMood = 'All';

  final _postService = PostService();
  final _userService = UserService();
  final _authService = AuthService();

  static const _moodTabs = ['All', 'Happy', 'Rant', 'Motivation'];

  // ── Burger menu ──────────────────────────────────────────────
  void _openBurgerMenu() {
    final cardBg  = AppTheme.adaptiveCard(context);
    final textCol = AppTheme.adaptiveText(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36, height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.adaptiveBorder(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              ListTile(
                leading: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryStart.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.settings_outlined,
                      color: AppTheme.primaryStart, size: 20),
                ),
                title: Text('Settings',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: textCol)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context,
                      MaterialPageRoute(
                          builder: (_) => const SettingsScreen()));
                },
              ),
              ListTile(
                leading: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout,
                      color: Colors.red, size: 20),
                ),
                title: const Text('Logout',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: Colors.red)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _handleLogout();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Logout',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) await _authService.signOut();
  }

  // ── Delete own post from feed ────────────────────────────────
  Future<void> _deletePost(PostModel post, String currentUid) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete post'),
        content: const Text(
            'This will permanently delete your post. Are you sure?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _postService.deletePost(post.id, currentUid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post deleted.')),
        );
      }
    }
  }

  // ── Navigate to another user's profile ──────────────────────
  void _goToProfile(String uid) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(uid: uid)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: AppTheme.adaptiveBg(context),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Mood',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Menu',
            onPressed: _openBurgerMenu,
          ),
        ],
      ),

      body: Column(
        children: [
          _buildMoodTabs(context),
          Expanded(
            child: StreamBuilder<UserModel?>(
              stream: _userService.currentUserStream(),
              builder: (context, userSnap) {
                final myCircle = userSnap.data?.circle ?? [];

                return StreamBuilder<List<PostModel>>(
                  key: ValueKey(_selectedMood),
                  stream: _postService.feedStream(
                    moodFilter: _selectedMood == 'All' ? null : _selectedMood,
                    myUid:      currentUid,
                    myCircle:   myCircle,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return _errorState(context);
                    }

                    final posts = snapshot.data ?? [];

                    if (posts.isEmpty) {
                      return _emptyState(context);
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.only(top: 8, bottom: 80),
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post           = posts[index];
                        final alreadyReacted = post.reactedBy.contains(currentUid);
                        final isOwnPost      = post.authorUid == currentUid &&
                            !post.isAnonymous;

                        return _FeedPostItem(
                          post:           post,
                          currentUid:     currentUid,
                          alreadyReacted: alreadyReacted,
                          isOwnPost:      isOwnPost,
                          onReact: () => _postService.reactToPost(
                            postId:         post.id,
                            uid:            currentUid,
                            alreadyReacted: alreadyReacted,
                          ),
                          onComment:    () => _openComments(context, post),
                          onRepost:     () => _handleRepost(post),
                          onDelete:     isOwnPost
                              ? () => _deletePost(post, currentUid)
                              : null,
                          onAuthorTap:  post.isAnonymous
                              ? null
                              : () => _goToProfile(post.authorUid),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Mood filter tabs ─────────────────────────────────────────
  Widget _buildMoodTabs(BuildContext context) {
    final cardBg  = AppTheme.adaptiveCard(context);
    final borderC = AppTheme.adaptiveBorder(context);
    final subCol  = AppTheme.adaptiveSubText(context);

    return Material(
      color: cardBg,
      elevation: 0,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cardBg,
          border: Border(bottom: BorderSide(color: borderC, width: 0.5)),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const ClampingScrollPhysics(),
          child: Row(
            children: _moodTabs.map((mood) {
              final isSelected = mood == _selectedMood;
              return GestureDetector(
                onTap: () {
                  if (_selectedMood != mood) {
                    setState(() => _selectedMood = mood);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 7),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected ? AppTheme.primaryStart : borderC,
                      width: isSelected ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    color: isSelected
                        ? AppTheme.primaryStart.withOpacity(0.08)
                        : Colors.transparent,
                  ),
                  child: Text(
                    mood,
                    style: TextStyle(
                      color: isSelected ? AppTheme.primaryStart : subCol,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      fontSize: 13,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    final subCol = AppTheme.adaptiveSubText(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_outlined, size: 48, color: subCol),
          const SizedBox(height: 12),
          Text(
            _selectedMood == 'All'
                ? 'No posts yet.\nBe the first to share your mood!'
                : 'No $_selectedMood posts yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: subCol, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _errorState(BuildContext context) {
    final subCol = AppTheme.adaptiveSubText(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off_outlined, size: 48, color: subCol),
          const SizedBox(height: 12),
          Text(
            'Could not load posts.\nCheck your connection.',
            textAlign: TextAlign.center,
            style: TextStyle(color: subCol, fontSize: 14),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => setState(() {}),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  void _openComments(BuildContext context, PostModel post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => CommentsSheet(post: post),
    );
  }

  Future<void> _handleRepost(PostModel post) async {
    final uid  = FirebaseAuth.instance.currentUser?.uid ?? '';
    final user = await _userService.fetchUser(uid);
    if (user == null) return;

    await _postService.repost(
      originalPost: post,
      myUsername:   user.username,
      myPhotoUrl:   user.photoUrl,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reposted! 🔁')),
      );
    }
  }
}

// ═════════════════════════════════════════════════════════════
// Single feed item — PostCard + optional delete menu for own posts
// ═════════════════════════════════════════════════════════════
class _FeedPostItem extends StatelessWidget {
  final PostModel       post;
  final String          currentUid;
  final bool            alreadyReacted;
  final bool            isOwnPost;
  final VoidCallback    onReact;
  final VoidCallback    onComment;
  final VoidCallback    onRepost;
  final VoidCallback?   onDelete;
  final VoidCallback?   onAuthorTap;

  const _FeedPostItem({
    required this.post,
    required this.currentUid,
    required this.alreadyReacted,
    required this.isOwnPost,
    required this.onReact,
    required this.onComment,
    required this.onRepost,
    this.onDelete,
    this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PostCard(
          post:           post,
          currentUserUid: currentUid,
          onReact:        onReact,
          onComment:      onComment,
          onRepost:       isOwnPost ? null : onRepost,
          // Pass author tap so usernames in PostCard become tappable.
          // Requires PostCard to accept this parameter — see app_widgets.dart.
          onAuthorTap:    onAuthorTap,
        ),
        // 3-dot delete menu on own posts (top-right corner)
        if (isOwnPost && onDelete != null)
          Positioned(
            top: 4, right: 4,
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz, size: 18),
              padding: EdgeInsets.zero,
              onSelected: (value) {
                if (value == 'delete') onDelete!();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red, size: 18),
                      SizedBox(width: 8),
                      Text('Delete post',
                          style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}