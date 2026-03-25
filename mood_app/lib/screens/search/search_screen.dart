// ─────────────────────────────────────────────────────────────
// lib/screens/search/search_screen.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/user_model.dart';
import '../../services/user_service.dart';
import '../../services/circle_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../settings/settings_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchCtrl    = TextEditingController();
  final _userService   = UserService();
  final _circleService = CircleService();
  final _authService   = AuthService();

  List<UserModel> _searchResults = [];
  bool _isSearching   = false;
  bool _searchLoading = false;

  final Set<String> _pendingRequests = {};

  String get _myUid => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _onSearchChanged(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _isSearching   = false;
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _isSearching   = true;
      _searchLoading = true;
    });

    final results = await _userService.searchUsers(query);
    if (mounted) {
      setState(() {
        _searchResults = results;
        _searchLoading = false;
      });
    }
  }

  Future<void> _sendCircleRequest(UserModel target) async {
    setState(() => _pendingRequests.add(target.uid));
    try {
      final me = await _userService.fetchUser(_myUid);
      await _circleService.sendRequest(
        toUid:        target.uid,
        fromUsername: me?.username ?? '',
        fromPhotoUrl: me?.photoUrl ?? '',
      );
    } catch (_) {
      if (mounted) setState(() => _pendingRequests.remove(target.uid));
    }
  }

  Future<void> _removeFromCircle(String targetUid) async {
    await _circleService.removeFromCircle(_myUid, targetUid);
    if (mounted) setState(() {});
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
              _BurgerTile(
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
                      MaterialPageRoute(
                          builder: (_) => const SettingsScreen()));
                },
              ),
              const SizedBox(height: 4),
              _BurgerTile(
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

  @override
  Widget build(BuildContext context) {
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);
    final inputBg = AppTheme.adaptiveInputFill(context);

    return Scaffold(
      backgroundColor: AppTheme.adaptiveBg(context),
      appBar: AppBar(
        backgroundColor: AppTheme.adaptiveCard(context),
        automaticallyImplyLeading: false,
        title: const Text('Find Friends',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_rounded),
            tooltip: 'Menu',
            onPressed: _openBurgerMenu,
          ),
        ],
      ),
      body: StreamBuilder<UserModel?>(
        stream: _userService.currentUserStream(),
        builder: (context, userSnap) {
          final myCircle = userSnap.data?.circle ?? [];

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Search bar ──────────────────────────────
                      Container(
                        decoration: BoxDecoration(
                          color: inputBg,
                          borderRadius:
                          BorderRadius.circular(AppRadius.full),
                          border: Border.all(
                            color: AppTheme.adaptiveBorder(context),
                            width: 1,
                          ),
                          boxShadow: AppShadow.xs,
                        ),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _onSearchChanged,
                          style: TextStyle(
                              color: textCol, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Search by username…',
                            hintStyle:
                            TextStyle(color: subCol, fontSize: 14),
                            prefixIcon: Icon(Icons.search_rounded,
                                color: subCol, size: 20),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                              icon: Icon(Icons.clear_rounded,
                                  color: subCol, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                _onSearchChanged('');
                              },
                            )
                                : null,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                                vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ),

              // ── Results ─────────────────────────────────────────
              if (_searchLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_isSearching && _searchResults.isEmpty)
                SliverFillRemaining(
                  child: AppEmptyState(
                    icon: Icons.person_search_outlined,
                    title: 'No users found',
                    subtitle: 'Try searching with a different name',
                  ),
                )
              else if (!_isSearching)
                  SliverFillRemaining(
                    child: AppEmptyState(
                      icon: Icons.group_add_outlined,
                      title: 'Find your friends',
                      subtitle:
                      'Search for users to add them to your circle',
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (context, i) {
                        final user      = _searchResults[i];
                        final isSelf    = user.uid == _myUid;
                        final inCircle  = myCircle.contains(user.uid);
                        final isPending =
                        _pendingRequests.contains(user.uid);

                        if (isSelf) return const SizedBox.shrink();

                        return _UserTile(
                          user:      user,
                          inCircle:  inCircle,
                          isPending: isPending,
                          onAdd:  () => _sendCircleRequest(user),
                          onRemove: () => _removeFromCircle(user.uid),
                        );
                      },
                      childCount: _searchResults.length,
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

// ── User tile ─────────────────────────────────────────────────
class _UserTile extends StatelessWidget {
  final UserModel  user;
  final bool       inCircle;
  final bool       isPending;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _UserTile({
    required this.user,
    required this.inCircle,
    required this.isPending,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);
    final cardBg  = AppTheme.adaptiveCard(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadow.xs,
        border: Border.all(
            color: AppTheme.adaptiveBorder(context), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 10),
        child: Row(
          children: [
            UserAvatar(
              photoUrl: user.photoUrl,
              username: user.username,
              radius: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.username,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: textCol,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  if (user.bio.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      user.bio,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: subCol,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Circle status button
            inCircle
                ? _StatusChip(
              label: 'In Circle',
              icon: Icons.check_circle_rounded,
              color: const Color(0xFF22C55E),
              onTap: onRemove,
            )
                : isPending
                ? _StatusChip(
              label: 'Requested',
              icon: Icons.hourglass_top_rounded,
              color: subCol,
              onTap: null,
            )
                : _StatusChip(
              label: 'Add',
              icon: Icons.person_add_rounded,
              color: AppTheme.primaryStart,
              onTap: onAdd,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Status chip ───────────────────────────────────────────────
class _StatusChip extends StatelessWidget {
  final String        label;
  final IconData      icon;
  final Color         color;
  final VoidCallback? onTap;

  const _StatusChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: color.withOpacity(0.3), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Burger menu tile ──────────────────────────────────────────
class _BurgerTile extends StatelessWidget {
  final IconData      icon;
  final String        label;
  final String        subtitle;
  final Color         iconBg;
  final Color         iconColor;
  final Color         textCol;
  final Color         subCol;
  final VoidCallback? onTap;

  const _BurgerTile({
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
                  size: 20, color: subCol.withOpacity(0.5)),
            ],
          ),
        ),
      ),
    );
  }
}