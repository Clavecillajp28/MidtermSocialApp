// ─────────────────────────────────────────────────────────────
// lib/screens/settings/settings_screen.dart
//
// SPEC #4: Added "Privacy" section with "Make my account private"
//          toggle. Updates Firestore in real time.
//
// SPEC #6: Burger menu (☰) always on the right in AppBar.
//          Settings is accessed FROM the burger menu, so its own
//          AppBar just needs a back arrow (automaticallyImplyLeading
//          stays true) — no extra burger needed here.
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../providers/theme_provider.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../models/user_model.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _authService = AuthService();
  final _userService = UserService();

  @override
  void initState() {
    super.initState();
    ThemeProvider.instance.addListener(_onThemeChange);
  }

  @override
  void dispose() {
    ThemeProvider.instance.removeListener(_onThemeChange);
    super.dispose();
  }

  void _onThemeChange() {
    if (mounted) setState(() {});
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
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

  @override
  Widget build(BuildContext context) {
    final isDark    = ThemeProvider.instance.isDark;
    final bg        = Theme.of(context).scaffoldBackgroundColor;
    final textColor =
        Theme.of(context).textTheme.bodyLarge?.color ?? AppTheme.textPrimary;
    final subCol = AppTheme.adaptiveSubText(context);

    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text('Settings',
            style: TextStyle(fontWeight: FontWeight.bold)),
        // SPEC #6: no extra actions needed — burger menu is in MainShell
      ),
      body: StreamBuilder<UserModel?>(
        stream: _userService.currentUserStream(),
        builder: (context, snap) {
          final user = snap.data;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Appearance ──────────────────────────────────
              _SectionHeader(label: 'Appearance'),
              const SizedBox(height: 8),
              _SettingsCard(
                child: SwitchListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  secondary: _IconBox(
                    color: isDark
                        ? AppTheme.primaryStart.withValues(alpha: 0.15)
                        : Colors.amber.withValues(alpha: 0.15),
                    icon: isDark ? Icons.dark_mode : Icons.light_mode,
                    iconColor: isDark ? AppTheme.primaryStart : Colors.amber,
                  ),
                  title: Text('Dark Mode',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: textColor)),
                  subtitle: Text(
                    isDark ? 'Switch to light mode' : 'Switch to dark mode',
                    style: TextStyle(fontSize: 12, color: subCol),
                  ),
                  value: isDark,
                  onChanged: (_) => ThemeProvider.instance.toggleTheme(),
                  activeColor: AppTheme.primaryStart,
                ),
              ),

              const SizedBox(height: 24),

              // ── SPEC #4: Privacy ─────────────────────────────
              _SectionHeader(label: 'Privacy'),
              const SizedBox(height: 8),
              _SettingsCard(
                child: SwitchListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  secondary: _IconBox(
                    color: Colors.purple.withValues(alpha: 0.12),
                    icon: Icons.lock_outline,
                    iconColor: Colors.purple,
                  ),
                  title: Text('Private Account',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: textColor)),
                  subtitle: Text(
                    user?.isPrivate == true
                        ? 'Only your circle can see your posts'
                        : 'Everyone can see your posts',
                    style: TextStyle(fontSize: 12, color: subCol),
                  ),
                  value: user?.isPrivate ?? false,
                  onChanged: snap.connectionState == ConnectionState.waiting
                      ? null
                      : (val) async {
                    await _userService.setPrivate(uid, val);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(val
                              ? 'Account is now private 🔒'
                              : 'Account is now public 🌐'),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  activeColor: Colors.purple,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'When private, only users in your Circle can see your posts '
                      'and reposts. Your username and bio remain visible to everyone.',
                  style: TextStyle(
                      fontSize: 12,
                      color: subCol,
                      height: 1.5),
                ),
              ),

              const SizedBox(height: 24),

              // ── Account ──────────────────────────────────────
              _SectionHeader(label: 'Account'),
              const SizedBox(height: 8),
              _SettingsCard(
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  leading: _IconBox(
                    color: Colors.red.withValues(alpha: 0.12),
                    icon: Icons.logout,
                    iconColor: Colors.red,
                  ),
                  title: const Text('Logout',
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: Colors.red)),
                  onTap: _handleLogout,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Helper widgets ────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppTheme.primaryStart,
        letterSpacing: 0.8,
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;
  const _SettingsCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _IconBox extends StatelessWidget {
  final Color    color;
  final IconData icon;
  final Color    iconColor;
  const _IconBox(
      {required this.color, required this.icon, required this.iconColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, color: iconColor, size: 20),
    );
  }
}