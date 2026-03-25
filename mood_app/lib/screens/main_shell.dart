// ─────────────────────────────────────────────────────────────
// lib/screens/main_shell.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'home/home_screen.dart';
import 'search/search_screen.dart';
import 'notifications/notifications_screen.dart';
import 'profile/profile_screen.dart';
import 'create/create_post_screen.dart';
import 'settings/settings_screen.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/circle_service.dart';
import '../theme/app_theme.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  static const List<Widget> _screens = [
    HomeScreen(),
    SearchScreen(),
    NotificationsScreen(),
    ProfileScreen(),
  ];

  final _notifService  = NotificationService();
  final _circleService = CircleService();
  final _authService   = AuthService();

  void _onNavTap(int navIndex) {
    if (navIndex == 2) {
      Navigator.push(
        context,
        PageRouteBuilder(
          fullscreenDialog: true,
          pageBuilder: (_, __, ___) => const CreatePostScreen(),
          transitionsBuilder: (_, anim, __, child) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      );
      return;
    }
    final screenIndex = navIndex < 2 ? navIndex : navIndex - 1;
    setState(() => _currentIndex = screenIndex);
  }

  int get _navIndex => _currentIndex < 2 ? _currentIndex : _currentIndex + 1;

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
              // Drag handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.adaptiveBorder(ctx),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                ),
              ),
              // Settings tile
              _MenuTile(
                icon: Icons.settings_outlined,
                label: 'Settings',
                subtitle: 'Theme, privacy & account',
                iconBg: AppTheme.primaryStart.withOpacity(0.12),
                iconColor: AppTheme.primaryStart,
                textCol: textCol,
                subCol: subCol,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
              ),
              const SizedBox(height: 4),
              // Logout tile
              _MenuTile(
                icon: Icons.logout_rounded,
                label: 'Log Out',
                subtitle: 'Sign out of your account',
                iconBg: Colors.red.withOpacity(0.10),
                iconColor: Colors.red,
                textCol: Colors.red,
                subCol: subCol,
                onTap: () async {
                  Navigator.pop(ctx);
                  await _handleLogout();
                },
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final cardBg = AppTheme.adaptiveCard(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: cardBg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: const Text('Log Out',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        content: const Text(
            'Are you sure you want to log out?',
            style: TextStyle(fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: TextStyle(color: AppTheme.adaptiveSubText(context))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log Out',
                style: TextStyle(
                    color: Colors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _authService.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final navBg    = AppTheme.adaptiveCard(context);
    final subColor = AppTheme.adaptiveSubText(context);

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      // ── Polished rounded bottom nav ──────────────────────────
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBg,
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl)),
          boxShadow: AppShadow.nav,
          border: Border(
            top: BorderSide(
              color: AppTheme.adaptiveBorder(context),
              width: 0.5,
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xl)),
          child: BottomNavigationBar(
            currentIndex: _navIndex,
            onTap: _onNavTap,
            type: BottomNavigationBarType.fixed,
            backgroundColor: navBg,
            elevation: 0,
            selectedItemColor: AppTheme.primaryStart,
            unselectedItemColor: subColor,
            selectedLabelStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins'),
            unselectedLabelStyle: const TextStyle(
                fontSize: 11, fontFamily: 'Poppins'),
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.search_outlined),
                activeIcon: Icon(Icons.search_rounded),
                label: 'Discover',
              ),
              // ── Centre Create button ─────────────────────────
              BottomNavigationBarItem(
                icon: _CreateButton(pressed: false),
                activeIcon: _CreateButton(pressed: true),
                label: '',
              ),
              // ── Activity with badge ──────────────────────────
              BottomNavigationBarItem(
                icon: _BadgedBellIcon(
                  notifService:  _notifService,
                  circleService: _circleService,
                  navBg: navBg,
                  filled: false,
                ),
                activeIcon: _BadgedBellIcon(
                  notifService:  _notifService,
                  circleService: _circleService,
                  navBg: navBg,
                  filled: true,
                ),
                label: 'Activity',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person_outline_rounded),
                activeIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Create (+) button ─────────────────────────────────────────
class _CreateButton extends StatelessWidget {
  final bool pressed;
  const _CreateButton({required this.pressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradientDiag,
        shape: BoxShape.circle,
        boxShadow: AppShadow.primaryGlow(AppTheme.primaryStart),
      ),
      child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
    );
  }
}

// ── Menu tile helper ──────────────────────────────────────────
class _MenuTile extends StatelessWidget {
  final IconData      icon;
  final String        label;
  final String        subtitle;
  final Color         iconBg;
  final Color         iconColor;
  final Color         textCol;
  final Color         subCol;
  final VoidCallback? onTap;

  const _MenuTile({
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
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

// ── Bell icon with combined notification + request badge ──────
class _BadgedBellIcon extends StatelessWidget {
  final NotificationService notifService;
  final CircleService       circleService;
  final Color               navBg;
  final bool                filled;

  const _BadgedBellIcon({
    required this.notifService,
    required this.circleService,
    required this.navBg,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _combinedCountStream(),
      builder: (context, snap) {
        final total = snap.data ?? 0;
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Icon(
              filled
                  ? Icons.notifications_rounded
                  : Icons.notifications_outlined,
            ),
            if (total > 0)
              Positioned(
                top: -4,
                right: -6,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    shape: BoxShape.circle,
                    border: Border.all(color: navBg, width: 1.5),
                  ),
                  constraints:
                  const BoxConstraints(minWidth: 14, minHeight: 14),
                  child: Text(
                    total > 9 ? '9+' : '$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Poppins',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Stream<int> _combinedCountStream() async* {
    await for (final notifCount in notifService.unreadCountStream()) {
      int requestCount = 0;
      await circleService.pendingRequestsStream().first.then((list) {
        requestCount = list.length;
      }).catchError((_) {});
      yield notifCount + requestCount;
    }
  }
}