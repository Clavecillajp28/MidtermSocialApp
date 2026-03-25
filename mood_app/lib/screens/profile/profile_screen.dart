// ─────────────────────────────────────────────────────────────
// lib/screens/profile/profile_screen.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../models/user_model.dart';
import '../../models/post_model.dart';
import '../../services/user_service.dart';
import '../../services/post_service.dart';
import '../../services/circle_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../comments/comments_sheet.dart';
import '../settings/settings_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String? uid;
  const ProfileScreen({super.key, this.uid});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final _userService   = UserService();
  final _postService   = PostService();
  final _circleService = CircleService();
  final _authService   = AuthService();

  late final TabController _tabController;
  late final String _profileUid;
  late final String _myUid;
  bool get _isOwnProfile => _profileUid == _myUid;

  String _myUsername = '';
  String _myPhotoUrl = '';
  bool   _uploading  = false;

  @override
  void initState() {
    super.initState();
    _myUid      = FirebaseAuth.instance.currentUser?.uid ?? '';
    _profileUid = widget.uid ?? _myUid;
    _tabController = TabController(length: 2, vsync: this);

    _userService.userStream(_myUid).first.then((u) {
      if (mounted && u != null) {
        setState(() {
          _myUsername = u.username;
          _myPhotoUrl = u.photoUrl;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openBurgerMenu() {
    final cardBg  = AppTheme.adaptiveCard(context);
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36, height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.adaptiveBorder(ctx),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
              _ProfileMenuTile(
                icon: Icons.settings_outlined,
                label: 'Settings',
                subtitle: 'Theme, privacy & account',
                iconBg: AppTheme.primaryStart.withOpacity(0.12),
                iconColor: AppTheme.primaryStart,
                textCol: textCol,
                subCol: subCol,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()));
                },
              ),
              const SizedBox(height: 4),
              _ProfileMenuTile(
                icon: Icons.logout_rounded,
                label: 'Log Out',
                subtitle: 'Sign out of your account',
                iconBg: Colors.red.withOpacity(0.10),
                iconColor: Colors.red,
                textCol: Colors.red,
                subCol: subCol,
                onTap: () async {
                  Navigator.pop(ctx);
                  await _authService.signOut();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source:       ImageSource.gallery,
      maxWidth:     512,
      maxHeight:    512,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      final ref = FirebaseStorage.instance.ref('avatars/$_myUid/profile.jpg');
      UploadTask task;
      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        task = ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      } else {
        task = ref.putFile(
            File(picked.path), SettableMetadata(contentType: 'image/jpeg'));
      }
      final snapshot = await task;
      final url      = await snapshot.ref.getDownloadURL();
      await _userService.updateProfile(uid: _myUid, photoUrl: url);
      if (mounted) setState(() => _myPhotoUrl = url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text('Profile photo updated!',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ]),
            backgroundColor: const Color(0xFF22C55E),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _deletePost(PostModel post) async {
    final cardBg = AppTheme.adaptiveCard(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: cardBg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: Text(post.isRepost ? 'Delete repost' : 'Delete post',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
            post.isRepost
                ? 'This will remove your repost.'
                : 'This will permanently delete your post.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete',
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _postService.deletePost(post.id, _myUid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(post.isRepost ? 'Repost removed.' : 'Post deleted.'),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg     = AppTheme.adaptiveBg(context);
    final subCol = AppTheme.adaptiveSubText(context);

    return Scaffold(
      backgroundColor: bg,
      body: StreamBuilder<UserModel?>(
        stream: _userService.userStream(_profileUid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final user = snap.data;
          if (user == null) {
            return Center(
                child: Text('User not found',
                    style: TextStyle(color: subCol)));
          }

          final bool isInCircle  = user.circle.contains(_myUid);
          final bool canSeePosts =
              !user.isPrivate || _isOwnProfile || isInCircle;

          return NestedScrollView(
            headerSliverBuilder: (context, _) => [
              _buildSliverAppBar(context, user, isInCircle),
            ],
            body: Column(
              children: [
                // ── Tab bar ──────────────────────────────────
                Container(
                  color: AppTheme.adaptiveCard(context),
                  child: TabBar(
                    controller: _tabController,
                    indicatorColor: AppTheme.primaryStart,
                    indicatorWeight: 2.5,
                    labelColor: AppTheme.primaryStart,
                    unselectedLabelColor: subCol,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        fontFamily: 'Poppins'),
                    unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        fontFamily: 'Poppins'),
                    tabs: const [
                      Tab(text: 'Posts'),
                      Tab(text: 'Reposts'),
                    ],
                  ),
                ),
                if (!canSeePosts)
                  Expanded(child: _PrivacyWall(user: user))
                else
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _PostsList(
                          stream:       _postService.userPostsStream(_profileUid),
                          myUid:        _myUid,
                          myUsername:   _myUsername,
                          myPhotoUrl:   _myPhotoUrl,
                          emptyLabel:   _isOwnProfile
                              ? 'No posts yet.\nTap + to share your mood!'
                              : '${user.username} has no posts yet.',
                          postService:  _postService,
                          isOwnProfile: _isOwnProfile,
                          onDelete:     _isOwnProfile ? _deletePost : null,
                          isRepostTab:  false,
                        ),
                        _PostsList(
                          stream:       _postService.userRepostsStream(_profileUid),
                          myUid:        _myUid,
                          myUsername:   _myUsername,
                          myPhotoUrl:   _myPhotoUrl,
                          emptyLabel:   _isOwnProfile
                              ? 'No reposts yet.'
                              : '${user.username} has no reposts yet.',
                          postService:  _postService,
                          isOwnProfile: _isOwnProfile,
                          onDelete:     _isOwnProfile ? _deletePost : null,
                          isRepostTab:  true,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  SliverAppBar _buildSliverAppBar(
      BuildContext context, UserModel user, bool isInCircle) {
    final textCol  = AppTheme.adaptiveText(context);
    final subCol   = AppTheme.adaptiveSubText(context);
    final borderC  = AppTheme.adaptiveBorder(context);
    final appBarBg = AppTheme.adaptiveCard(context);
    final isDark   = Theme.of(context).brightness == Brightness.dark;

    return SliverAppBar(
      expandedHeight: 292,
      pinned: true,
      backgroundColor:  appBarBg,
      foregroundColor:  textCol,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: !_isOwnProfile,
      title: Text(
        user.username,
        style: TextStyle(
            fontWeight: FontWeight.bold, fontSize: 17, color: textCol),
      ),
      actions: [
        if (_isOwnProfile)
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => EditProfileScreen(user: user)),
            ),
            icon: const Icon(Icons.edit_outlined,
                size: 15, color: AppTheme.primaryStart),
            label: const Text('Edit',
                style: TextStyle(
                    color: AppTheme.primaryStart,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    fontFamily: 'Poppins')),
          ),
        IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Menu',
          onPressed: _openBurgerMenu,
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          color: appBarBg,
          child: Column(
            children: [
              // Gradient decorative strip at top
              Container(
                height: 6,
                decoration: const BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 52, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Avatar
                          GestureDetector(
                            onTap: _isOwnProfile
                                ? _pickAndUploadAvatar
                                : null,
                            child: Stack(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: const BoxDecoration(
                                    gradient: AppTheme.primaryGradient,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: appBarBg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: UserAvatar(
                                      photoUrl: user.photoUrl,
                                      username: user.username,
                                      radius: 36,
                                    ),
                                  ),
                                ),
                                if (_isOwnProfile)
                                  Positioned(
                                    bottom: 2, right: 2,
                                    child: Container(
                                      width: 26, height: 26,
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.primaryGradientDiag,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: appBarBg, width: 2),
                                      ),
                                      child: _uploading
                                          ? const Padding(
                                        padding: EdgeInsets.all(5),
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white),
                                      )
                                          : const Icon(
                                          Icons.camera_alt_rounded,
                                          size: 12,
                                          color: Colors.white),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          // Stats
                          Expanded(
                            child: _ProfileStats(
                              profileUid:  _profileUid,
                              postService: _postService,
                              user:        user,
                              borderC:     borderC,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Username + private badge
                      Row(
                        children: [
                          Text(
                            user.username,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: textCol,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (user.isPrivate)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                  color: isDark
                                      ? AppTheme.darkInputFill
                                      : const Color(0xFFF3F4F6),
                                  borderRadius:
                                  BorderRadius.circular(AppRadius.xs)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock_outline_rounded,
                                      size: 11, color: subCol),
                                  const SizedBox(width: 3),
                                  Text('Private',
                                      style: TextStyle(
                                          fontSize: 11, color: subCol,
                                          fontFamily: 'Poppins')),
                                ],
                              ),
                            ),
                        ],
                      ),
                      if (user.bio.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(user.bio,
                            style: TextStyle(
                                fontSize: 13, color: subCol,
                                fontFamily: 'Poppins')),
                      ],
                      const SizedBox(height: 10),
                      if (!_isOwnProfile)
                        _CircleButton(
                          myUid:          _myUid,
                          myUsername:     _myUsername,
                          myPhotoUrl:     _myPhotoUrl,
                          targetUid:      _profileUid,
                          targetUsername: user.username,
                          isInCircle:     isInCircle,
                          circleService:  _circleService,
                          userCircle:     user.circle,
                        ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Profile stats row
// ═══════════════════════════════════════════════════════════
class _ProfileStats extends StatelessWidget {
  final String      profileUid;
  final PostService postService;
  final UserModel   user;
  final Color       borderC;

  const _ProfileStats({
    required this.profileUid,
    required this.postService,
    required this.user,
    required this.borderC,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PostModel>>(
      stream: postService.userPostsStream(profileUid),
      builder: (context, origSnap) {
        return StreamBuilder<List<PostModel>>(
          stream: postService.userRepostsStream(profileUid),
          builder: (context, repostSnap) {
            final origCount   = origSnap.data?.length   ?? 0;
            final repostCount = repostSnap.data?.length ?? 0;
            final total       = origCount + repostCount;

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatColumn(label: 'Posts',     value: '$total'),
                Container(height: 32, width: 1, color: borderC),
                _StatColumn(label: 'Reactions', value: '${user.totalReacts}'),
                Container(height: 32, width: 1, color: borderC),
                _StatColumn(label: 'Circle',    value: '${user.circle.length}'),
              ],
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Posts / Reposts list
// ═══════════════════════════════════════════════════════════
class _PostsList extends StatelessWidget {
  final Stream<List<PostModel>>           stream;
  final String                            myUid;
  final String                            myUsername;
  final String                            myPhotoUrl;
  final String                            emptyLabel;
  final PostService                       postService;
  final bool                              isOwnProfile;
  final Future<void> Function(PostModel)? onDelete;
  final bool                              isRepostTab;

  const _PostsList({
    required this.stream,
    required this.myUid,
    required this.myUsername,
    required this.myPhotoUrl,
    required this.emptyLabel,
    required this.postService,
    required this.isOwnProfile,
    required this.isRepostTab,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final subCol  = AppTheme.adaptiveSubText(context);
    final borderC = AppTheme.adaptiveBorder(context);

    return StreamBuilder<List<PostModel>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final posts = snap.data ?? [];

        if (posts.isEmpty) {
          return AppEmptyState(
            icon: isRepostTab
                ? Icons.repeat_rounded
                : Icons.article_outlined,
            title: isRepostTab ? 'No reposts yet' : 'No posts yet',
            subtitle: emptyLabel,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 80),
          itemCount: posts.length,
          itemBuilder: (context, i) {
            final post    = posts[i];
            final reacted = post.reactedBy.contains(myUid);

            if (isRepostTab) {
              return _RepostCard(
                repost:      post,
                myUid:       myUid,
                myUsername:  myUsername,
                myPhotoUrl:  myPhotoUrl,
                postService: postService,
                onDelete:    isOwnProfile ? onDelete : null,
                subCol:      subCol,
                borderC:     borderC,
              );
            }

            return _DeletablePostCard(
              post:         post,
              myUid:        myUid,
              myUsername:   myUsername,
              myPhotoUrl:   myPhotoUrl,
              postService:  postService,
              reacted:      reacted,
              isOwnProfile: isOwnProfile,
              onDelete:     onDelete,
            );
          },
        );
      },
    );
  }
}

// ── Normal post card with optional delete ────────────────────
class _DeletablePostCard extends StatelessWidget {
  final PostModel   post;
  final String      myUid;
  final String      myUsername;
  final String      myPhotoUrl;
  final PostService postService;
  final bool        reacted;
  final bool        isOwnProfile;
  final Future<void> Function(PostModel)? onDelete;

  const _DeletablePostCard({
    required this.post,
    required this.myUid,
    required this.myUsername,
    required this.myPhotoUrl,
    required this.postService,
    required this.reacted,
    required this.isOwnProfile,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PostCard(
          post:           post,
          currentUserUid: myUid,
          onReact: () => postService.reactToPost(
            postId:         post.id,
            uid:            myUid,
            alreadyReacted: reacted,
          ),
          onComment: () => _openComments(context, post),
          onRepost: isOwnProfile
              ? null
              : () => postService.repost(
            originalPost: post,
            myUsername:   myUsername,
            myPhotoUrl:   myPhotoUrl,
          ),
        ),
        if (isOwnProfile && onDelete != null)
          Padding(
            padding: const EdgeInsets.only(right: 20, bottom: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onDelete!(post),
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 14, color: Colors.red),
                label: const Text('Delete',
                    style: TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                        fontFamily: 'Poppins')),
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4)),
              ),
            ),
          ),
      ],
    );
  }

  void _openComments(BuildContext context, PostModel post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => CommentsSheet(post: post),
    );
  }
}

// ── Threads-style repost card ─────────────────────────────────
class _RepostCard extends StatelessWidget {
  final PostModel   repost;
  final String      myUid;
  final String      myUsername;
  final String      myPhotoUrl;
  final PostService postService;
  final Future<void> Function(PostModel)? onDelete;
  final Color       subCol;
  final Color       borderC;

  const _RepostCard({
    required this.repost,
    required this.myUid,
    required this.myUsername,
    required this.myPhotoUrl,
    required this.postService,
    required this.subCol,
    required this.borderC,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final origName = repost.originalAuthorUsername.isNotEmpty
        ? repost.originalAuthorUsername
        : 'someone';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 4),
          child: Row(
            children: [
              Icon(Icons.repeat_rounded, size: 13, color: subCol),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'You reposted $origName\'s post',
                  style: TextStyle(
                      fontSize: 12,
                      color: subCol,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Poppins'),
                ),
              ),
              Text(
                timeago.format(repost.createdAt),
                style: TextStyle(fontSize: 11, color: subCol),
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(color: borderC, width: 1),
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: PostCard(
              post:           repost,
              currentUserUid: myUid,
              onReact: () => postService.reactToPost(
                postId:         repost.id,
                uid:            myUid,
                alreadyReacted: repost.reactedBy.contains(myUid),
              ),
              onComment: () => _openComments(context, repost),
              onRepost:  null,
            ),
          ),
        ),
        if (onDelete != null)
          Padding(
            padding: const EdgeInsets.only(right: 20, bottom: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onDelete!(repost),
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 14, color: Colors.red),
                label: const Text('Delete repost',
                    style: TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                        fontFamily: 'Poppins')),
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4)),
              ),
            ),
          ),
        Divider(height: 1, color: borderC),
      ],
    );
  }

  void _openComments(BuildContext context, PostModel post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.adaptiveCard(context),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => CommentsSheet(post: post),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Privacy wall
// ═══════════════════════════════════════════════════════════
class _PrivacyWall extends StatelessWidget {
  final UserModel user;
  const _PrivacyWall({required this.user});

  @override
  Widget build(BuildContext context) {
    final subCol = AppTheme.adaptiveSubText(context);
    return AppEmptyState(
      icon: Icons.lock_outline_rounded,
      title: 'This account is private',
      subtitle:
      'Add ${user.username} to your circle\nto see their posts.',
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Circle button (add / pending / in-circle)
// ═══════════════════════════════════════════════════════════
class _CircleButton extends StatefulWidget {
  final String        myUid;
  final String        myUsername;
  final String        myPhotoUrl;
  final String        targetUid;
  final String        targetUsername;
  final bool          isInCircle;
  final CircleService circleService;
  final List<String>  userCircle;

  const _CircleButton({
    required this.myUid,
    required this.myUsername,
    required this.myPhotoUrl,
    required this.targetUid,
    required this.targetUsername,
    required this.isInCircle,
    required this.circleService,
    required this.userCircle,
  });

  @override
  State<_CircleButton> createState() => _CircleButtonState();
}

class _CircleButtonState extends State<_CircleButton> {
  String _status  = 'loading';
  bool   _loading = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final status = await widget.circleService
        .requestStatus(widget.myUid, widget.targetUid);
    if (mounted) setState(() => _status = status);
  }

  Future<void> _onTap() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      if (_status == 'none') {
        await widget.circleService.sendRequest(
          toUid:        widget.targetUid,
          fromUsername: widget.myUsername,
          fromPhotoUrl: widget.myPhotoUrl,
        );
        setState(() => _status = 'pending_sent');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Circle request sent to ${widget.targetUsername}! 🔗'),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
          ));
        }
      } else if (_status == 'pending_sent') {
        await widget.circleService.cancelRequest(widget.targetUid);
        setState(() => _status = 'none');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_status == 'loading') {
      return const SizedBox(
          height: 36,
          child:
          Center(child: CircularProgressIndicator(strokeWidth: 2)));
    }

    final String   label;
    final Color    color;
    final IconData icon;

    if (_status == 'circle') {
      label = 'In Circle';
      color = const Color(0xFF22C55E);
      icon  = Icons.check_circle_rounded;
    } else if (_status == 'pending_sent') {
      label = 'Requested';
      color = AppTheme.adaptiveSubText(context);
      icon  = Icons.hourglass_top_rounded;
    } else {
      label = 'Add to Circle';
      color = AppTheme.primaryStart;
      icon  = Icons.group_add_outlined;
    }

    return GestureDetector(
      onTap: _status == 'circle' ? null : _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
        ),
        child: _loading
            ? SizedBox(
            width: 16, height: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: color))
            : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins')),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Stat column
// ═══════════════════════════════════════════════════════════
class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: textCol,
                fontFamily: 'Poppins')),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
                fontSize: 11, color: subCol, fontFamily: 'Poppins')),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Profile menu tile
// ═══════════════════════════════════════════════════════════
class _ProfileMenuTile extends StatelessWidget {
  final IconData  icon;
  final String    label;
  final String    subtitle;
  final Color     iconBg;
  final Color     iconColor;
  final Color     textCol;
  final Color     subCol;
  final VoidCallback? onTap;

  const _ProfileMenuTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.iconBg,
    required this.iconColor,
    required this.textCol,
    required this.subCol,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm, vertical: AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: textCol,
                            fontFamily: 'Poppins')),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 12,
                            color: subCol,
                            fontFamily: 'Poppins')),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: subCol.withOpacity(0.4)),
            ],
          ),
        ),
      ),
    );
  }
}