// ─────────────────────────────────────────────────────────────
// lib/screens/auth/login_screen.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey      = GlobalKey<FormState>();
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool    _loading     = false;
  bool    _obscurePass = true;
  String? _errorMsg;

  final _authService = AuthService();

  // Entrance animation
  late final AnimationController _animCtrl;
  late final Animation<double>   _fadeAnim;
  late final Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(
        parent: _animCtrl, curve: const Interval(0.0, 0.7, curve: Curves.easeOut));
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() { _loading = true; _errorMsg = null; });

    final error = await _authService.signIn(
      email:    _emailCtrl.text,
      password: _passwordCtrl.text,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      setState(() => _errorMsg = error);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(children: [
          Icon(Icons.check_circle_rounded, color: Colors.white),
          SizedBox(width: 10),
          Text('Welcome back! 👋',
              style: TextStyle(fontWeight: FontWeight.w600)),
        ]),
        backgroundColor: const Color(0xFF22C55E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark    = Theme.of(context).brightness == Brightness.dark;
    final cardBg    = AppTheme.adaptiveCard(context);
    final textCol   = AppTheme.adaptiveText(context);
    final subCol    = AppTheme.adaptiveSubText(context);
    final gradient  = isDark
        ? AppTheme.darkBackgroundGradient
        : AppTheme.backgroundGradient;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: gradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: AppTheme.responsivePadH(context),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // ── Hero section ──────────────────────────
                        _HeroSection(textCol: textCol, subCol: subCol),
                        const SizedBox(height: AppSpacing.xxxl),

                        // ── Login card ───────────────────────────
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.xxl),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius:
                            BorderRadius.circular(AppRadius.xxl),
                            boxShadow: AppShadow.lg,
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome back',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: textCol,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Sign in to continue',
                                  style: TextStyle(
                                      fontSize: 13, color: subCol),
                                ),
                                const SizedBox(height: AppSpacing.xl),

                                // Email
                                FieldLabel('Email', required: true),
                                TextFormField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  style: TextStyle(
                                      color: textCol, fontSize: 14),
                                  decoration: const InputDecoration(
                                    hintText: 'your@email.com',
                                    prefixIcon: Icon(
                                        Icons.email_outlined, size: 18),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return 'Please enter your email';
                                    }
                                    if (!v.contains('@')) {
                                      return 'Enter a valid email';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                // Password
                                FieldLabel('Password', required: true),
                                TextFormField(
                                  controller: _passwordCtrl,
                                  obscureText: _obscurePass,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _handleSignIn(),
                                  style: TextStyle(
                                      color: textCol, fontSize: 14),
                                  decoration: InputDecoration(
                                    hintText: '••••••••',
                                    prefixIcon: const Icon(
                                        Icons.lock_outline_rounded, size: 18),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePass
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: subCol,
                                        size: 19,
                                      ),
                                      onPressed: () => setState(
                                              () => _obscurePass = !_obscurePass),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return 'Please enter your password';
                                    }
                                    return null;
                                  },
                                ),

                                // Error message
                                if (_errorMsg != null) ...[
                                  const SizedBox(height: AppSpacing.md),
                                  ErrorBanner(_errorMsg!),
                                ],

                                const SizedBox(height: AppSpacing.xxl),
                                GradientButton(
                                  label:     'Sign In',
                                  onPressed: _handleSignIn,
                                  isLoading: _loading,
                                ),
                              ],
                            ),
                          ),
                        ),

                        // ── Sign-up link ─────────────────────────
                        const SizedBox(height: AppSpacing.xl),
                        _AuthFooter(
                          message: "Don't have an account?",
                          actionLabel: 'Sign Up',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const SignupScreen()),
                          ),
                          subCol: subCol,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Shared hero section ───────────────────────────────────────
class _HeroSection extends StatelessWidget {
  final Color textCol;
  final Color subCol;
  const _HeroSection({required this.textCol, required this.subCol});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradientDiag,
            shape: BoxShape.circle,
            boxShadow: AppShadow.primaryGlow(AppTheme.primaryStart),
          ),
          child: const Icon(Icons.favorite_rounded,
              color: Colors.white, size: 38),
        ),
        const SizedBox(height: 14),
        ShaderMask(
          shaderCallback: (bounds) =>
              AppTheme.primaryGradient.createShader(bounds),
          child: const Text(
            'Mood',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontFamily: 'Poppins',
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Express yourself, your way',
          style: TextStyle(
              fontSize: 13.5,
              color: subCol,
              fontFamily: 'Poppins'),
        ),
      ],
    );
  }
}

// ── Auth footer link ──────────────────────────────────────────
class _AuthFooter extends StatelessWidget {
  final String    message;
  final String    actionLabel;
  final VoidCallback onTap;
  final Color     subCol;

  const _AuthFooter({
    required this.message,
    required this.actionLabel,
    required this.onTap,
    required this.subCol,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(message,
            style: TextStyle(color: subCol, fontSize: 13.5)),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onTap,
          child: const Text(
            'Sign Up',
            style: TextStyle(
              color: AppTheme.primaryStart,
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              fontFamily: 'Poppins',
            ),
          ),
        ),
      ],
    );
  }
}