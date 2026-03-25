// ─────────────────────────────────────────────────────────────
// lib/screens/auth/signup_screen.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey      = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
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
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() { _loading = true; _errorMsg = null; });

    final error = await _authService.signUp(
      username: _usernameCtrl.text,
      email:    _emailCtrl.text,
      password: _passwordCtrl.text,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      setState(() => _errorMsg = error);
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.xxl)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradientDiag,
                  shape: BoxShape.circle,
                  boxShadow: AppShadow.primaryGlow(AppTheme.primaryStart),
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 34),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text(
                'Account Created! 🎉',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    fontFamily: 'Poppins'),
              ),
              const SizedBox(height: 8),
              Text(
                'You can now sign in with your new account.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.adaptiveSubText(_),
                    fontFamily: 'Poppins'),
              ),
              const SizedBox(height: AppSpacing.xl),
              GradientButton(
                label: 'Sign In Now',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark   = Theme.of(context).brightness == Brightness.dark;
    final cardBg   = AppTheme.adaptiveCard(context);
    final textCol  = AppTheme.adaptiveText(context);
    final subCol   = AppTheme.adaptiveSubText(context);
    final gradient = isDark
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
                      children: [
                        // ── Hero ─────────────────────────────────
                        _SignupHero(textCol: textCol, subCol: subCol),
                        const SizedBox(height: AppSpacing.xxxl),

                        // ── Signup card ──────────────────────────
                        Container(
                          padding:
                          const EdgeInsets.all(AppSpacing.xxl),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius:
                            BorderRadius.circular(AppRadius.xxl),
                            boxShadow: AppShadow.lg,
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Create account',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: textCol,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Join the Mood community',
                                  style: TextStyle(
                                      fontSize: 13, color: subCol),
                                ),
                                const SizedBox(height: AppSpacing.xl),

                                // Username
                                FieldLabel('Username', required: true),
                                TextFormField(
                                  controller: _usernameCtrl,
                                  textInputAction: TextInputAction.next,
                                  style: TextStyle(
                                      color: textCol, fontSize: 14),
                                  decoration: const InputDecoration(
                                    hintText: 'johndoe',
                                    prefixIcon: Icon(
                                        Icons.alternate_email_rounded,
                                        size: 18),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) {
                                      return 'Please enter a username';
                                    }
                                    if (v.trim().length < 3) {
                                      return 'At least 3 characters';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: AppSpacing.lg),

                                // Email
                                FieldLabel('Email', required: true),
                                TextFormField(
                                  controller: _emailCtrl,
                                  keyboardType:
                                  TextInputType.emailAddress,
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
                                  onFieldSubmitted: (_) => _handleSignUp(),
                                  style: TextStyle(
                                      color: textCol, fontSize: 14),
                                  decoration: InputDecoration(
                                    hintText: '••••••••',
                                    prefixIcon: const Icon(
                                        Icons.lock_outline_rounded,
                                        size: 18),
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
                                      return 'Please enter a password';
                                    }
                                    if (v.trim().length < 6) {
                                      return 'At least 6 characters';
                                    }
                                    return null;
                                  },
                                ),

                                // Error
                                if (_errorMsg != null) ...[
                                  const SizedBox(height: AppSpacing.md),
                                  ErrorBanner(_errorMsg!),
                                ],

                                const SizedBox(height: AppSpacing.xxl),
                                GradientButton(
                                  label:     'Create Account',
                                  onPressed: _handleSignUp,
                                  isLoading: _loading,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: AppSpacing.xl),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Already have an account? ',
                                style: TextStyle(
                                    color: subCol, fontSize: 13.5)),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: const Text(
                                'Sign In',
                                style: TextStyle(
                                  color: AppTheme.primaryStart,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                          ],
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

class _SignupHero extends StatelessWidget {
  final Color textCol;
  final Color subCol;
  const _SignupHero({required this.textCol, required this.subCol});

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