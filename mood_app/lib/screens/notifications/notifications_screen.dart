// lib/screens/notifications/notifications_screen.dart
//
// FIXES:
//   1. Burger menu (☰) added to top-right of AppBar — consistent with all screens.
//   2. Notification routing fixed:
//        react / comment / comment_reply → open CommentsSheet (see the post)
//        repost                          → navigate to reposter's profile
//        circle_request                  → switch to Requests tab
//        circle_accept                   → navigate to the acceptor's profile
//   3. Requests tab has a live badge count.
//   4. markAllRead() only called manually — not on init.

import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../models/notification_model.dart';
import '../../models/user_model.dart';
import '../../models/circle_request_model.dart';
import '../../models/post_model.dart';
import '../../services/notification_service.dart';
import '../../services/user_service.dart';
import '../../services/circle_service.dart';
import '../../services/post_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../comments/comments_sheet.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  final _notifService  = NotificationService();
  final _userService   = UserService();
  final _circleService = CircleService();
  final _postService   = PostService();
  final _authService   = AuthService();

  late final TabController _tabController;
  final Map<String, UserModel?> _userCache = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Do NOT call markAllRead() here — it clears badges before user sees them.
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<UserModel?> _getSender(String uid) async {
    if (_userCache.containsKey(uid)) return _userCache[uid];
    final user = await _userService.fetchUser(uid);
    if (mounted) _userCache[uid] = user;
    return user;
  }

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
                      MaterialPageRoute(builder: (_) => const SettingsScreen()));
                },
              ),
              ListTile(
                leading: Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.logout, color: Colors.red, size: 20),
                ),
                title: const Text('Logout',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: Colors.red)),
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

  // ── Proper notification routing ──────────────────────────────
  Future<void> _onNotifTap(NotificationModel notif) async {
    await _notifService.markRead(notif.id);
    if (!mounted) return;

    switch (notif.type) {
    // Switch to Requests tab so user can accept/reject
      case 'circle_request':
        _tabController.animateTo(1);
        return;

    // Navigate to the profile of whoever accepted your request
      case 'circle_accept':
        if (notif.fromUid.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProfileScreen(uid: notif.fromUid),
            ),
          );
        }
        return;

    // Navigate to the reposter's profile (shows their Reposts tab)
      case 'repost':
        if (notif.fromUid.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ProfileScreen(uid: notif.fromUid),
            ),
          );
        }
        return;

    // Open the post with its comments (react, comment, reply)
      case 'react':
      case 'comment':
      case 'comment_reply':
        if (notif.postId.isEmpty) return;
        await _openPostComments(notif.postId);
        return;

    // Fallback: if there's a postId, open comments
      default:
        if (notif.postId.isNotEmpty) {
          await _openPostComments(notif.postId);
        }
    }
  }

  Future<void> _openPostComments(String postId) async {
    try {
      final post = await _postService.getPost(postId);
      if (post == null || !mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.adaptiveCard(context),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => CommentsSheet(post: post),
      );
    } catch (_) {
      // Post may have been deleted
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg     = AppTheme.adaptiveBg(context);
    final subCol = AppTheme.adaptiveSubText(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Activity',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton(
            onPressed: _notifService.markAllRead,
            child: const Text(
              'Mark all read',
              style: TextStyle(color: AppTheme.primaryStart, fontSize: 13),
            ),
          ),
          // Burger menu — consistent with all other screens
          IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Menu',
            onPressed: _openBurgerMenu,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryStart,
          labelColor: AppTheme.primaryStart,
          unselectedLabelColor: subCol,
          labelStyle:
          const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: [
            const Tab(text: 'Notifications'),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Requests'),
                  const SizedBox(width: 6),
                  StreamBuilder<int>(
                    stream: _circleService.pendingRequestCountStream(),
                    builder: (ctx, snap) {
                      final count = snap.data ?? 0;
                      if (count == 0) return const SizedBox.shrink();
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryStart,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _NotificationsTab(
            notifService: _notifService,
            getSender:    _getSender,
            onTap:        _onNotifTap,
            onSenderTap:  (uid) => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen(uid: uid)),
            ),
          ),
          _RequestsTab(
            circleService: _circleService,
            userService:   _userService,
            onSenderTap:   (uid) => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen(uid: uid)),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════
// Notifications Tab
// ═════════════════════════════════════════════════════════════
class _NotificationsTab extends StatelessWidget {
  final NotificationService                       notifService;
  final Future<UserModel?> Function(String)       getSender;
  final Future<void> Function(NotificationModel)  onTap;
  final void Function(String uid)                 onSenderTap;

  const _NotificationsTab({
    required this.notifService,
    required this.getSender,
    required this.onTap,
    required this.onSenderTap,
  });

  @override
  Widget build(BuildContext context) {
    final subCol  = AppTheme.adaptiveSubText(context);
    final borderC = AppTheme.adaptiveBorder(context);

    return StreamBuilder<List<NotificationModel>>(
      stream: notifService.notificationStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final notifs = snap.data ?? [];

        if (notifs.isEmpty) {
          return _emptyState(
            context,
            icon: Icons.notifications_none_outlined,
            title: 'No notifications yet',
            subtitle:
            'When someone reacts, comments\nor reposts, you\'ll see it here.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: notifs.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, color: borderC, indent: 72),
          itemBuilder: (context, i) {
            final notif = notifs[i];
            return FutureBuilder<UserModel?>(
              future: getSender(notif.fromUid),
              builder: (context, userSnap) {
                final sender = userSnap.data;
                return _NotifTile(
                  notif:       notif,
                  sender:      sender,
                  onTap:       () => onTap(notif),
                  onSenderTap: sender != null
                      ? () => onSenderTap(notif.fromUid)
                      : null,
                );
              },
            );
          },
        );
      },
    );
  }
}

// ── Single notification tile ──────────────────────────────────
class _NotifTile extends StatelessWidget {
  final NotificationModel notif;
  final UserModel?        sender;
  final VoidCallback      onTap;
  final VoidCallback?     onSenderTap;

  const _NotifTile({
    required this.notif,
    required this.sender,
    required this.onTap,
    this.onSenderTap,
  });

  @override
  Widget build(BuildContext context) {
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);

    return InkWell(
      onTap: onTap,
      child: Container(
        color: notif.isRead ? null : AppTheme.primaryStart.withOpacity(0.05),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tappable avatar → navigates to sender's profile
            GestureDetector(
              onTap: onSenderTap,
              child: UserAvatar(
                photoUrl: sender?.photoUrl ?? '',
                username: sender?.username ?? '?',
                radius:   22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      children: [
                        WidgetSpan(
                          child: GestureDetector(
                            onTap: onSenderTap,
                            child: Text(
                              sender?.username ?? 'Someone',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: textCol),
                            ),
                          ),
                        ),
                        TextSpan(
                          text: ' ${notif.message}',
                          style: TextStyle(
                              fontSize: 14,
                              color: textCol),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeago.format(notif.createdAt),
                    style: TextStyle(fontSize: 11, color: subCol),
                  ),
                ],
              ),
            ),
            if (!notif.isRead)
              Container(
                width: 8, height: 8,
                margin: const EdgeInsets.only(top: 6),
                decoration: const BoxDecoration(
                  color: AppTheme.primaryStart,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════
// Requests Tab
// ═════════════════════════════════════════════════════════════
class _RequestsTab extends StatelessWidget {
  final CircleService           circleService;
  final UserService             userService;
  final void Function(String)   onSenderTap;

  const _RequestsTab({
    required this.circleService,
    required this.userService,
    required this.onSenderTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderC = AppTheme.adaptiveBorder(context);

    return StreamBuilder<List<CircleRequestModel>>(
      stream: circleService.pendingRequestsStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final requests = snap.data ?? [];

        if (requests.isEmpty) {
          return _emptyState(
            context,
            icon: Icons.group_add_outlined,
            title: 'No circle requests',
            subtitle:
            'When someone wants to add\nyou to their circle, it shows here.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: requests.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, color: borderC, indent: 72),
          itemBuilder: (context, i) {
            final req = requests[i];
            return _RequestTile(
              request:       req,
              circleService: circleService,
              onSenderTap:   () => onSenderTap(req.fromUid),
            );
          },
        );
      },
    );
  }
}

// ── Single request tile ───────────────────────────────────────
class _RequestTile extends StatefulWidget {
  final CircleRequestModel request;
  final CircleService      circleService;
  final VoidCallback       onSenderTap;

  const _RequestTile({
    required this.request,
    required this.circleService,
    required this.onSenderTap,
  });

  @override
  State<_RequestTile> createState() => _RequestTileState();
}

class _RequestTileState extends State<_RequestTile> {
  bool _loading = false;

  Future<void> _accept() async {
    setState(() => _loading = true);
    try {
      await widget.circleService.acceptRequest(widget.request);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${widget.request.fromUsername} added to your circle! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _reject() async {
    setState(() => _loading = true);
    try {
      await widget.circleService.rejectRequest(widget.request);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);
    final req     = widget.request;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Tappable avatar → view sender's profile
          GestureDetector(
            onTap: widget.onSenderTap,
            child: UserAvatar(
              photoUrl: req.fromPhotoUrl,
              username: req.fromUsername,
              radius:   22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: widget.onSenderTap,
                  child: Text(
                    req.fromUsername,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textCol),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Wants to add you to their circle',
                  style: TextStyle(fontSize: 12, color: subCol),
                ),
                const SizedBox(height: 2),
                Text(
                  timeago.format(req.createdAt),
                  style: TextStyle(fontSize: 11, color: subCol),
                ),
              ],
            ),
          ),
          if (_loading)
            const SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else ...[
            _ActionButton(
              label: 'Accept',
              color: AppTheme.primaryStart,
              onTap: _accept,
            ),
            const SizedBox(width: 8),
            _ActionButton(
              label: 'Decline',
              color: Colors.grey.shade400,
              onTap: _reject,
            ),
          ],
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String       label;
  final Color        color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Shared empty-state widget
// ─────────────────────────────────────────────────────────────
Widget _emptyState(
    BuildContext context, {
      required IconData icon,
      required String   title,
      required String   subtitle,
    }) {
  final subCol = AppTheme.adaptiveSubText(context);
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 56, color: subCol),
        const SizedBox(height: 12),
        Text(title,
            style: TextStyle(
                color: subCol,
                fontSize: 15,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(color: subCol, fontSize: 13),
        ),
      ],
    ),
  );
}