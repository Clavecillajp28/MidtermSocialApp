// ─────────────────────────────────────────────────────────────
// lib/screens/create/create_post_screen.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/post_service.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _contentCtrl = TextEditingController();
  final _postService = PostService();
  final _userService = UserService();
  final _picker      = ImagePicker();

  String    _selectedMood  = 'Happy';
  bool      _isAnonymous   = false;
  bool      _autoDelete24h = false;
  bool      _circleOnly    = false;
  bool      _isPosting     = false;

  XFile?     _pickedFile;
  File?      _imageFile;
  Uint8List? _imageBytes;

  final List<Map<String, dynamic>> _moods = [
    {'label': 'Happy',      'emoji': '😊', 'color': AppTheme.happyColor},
    {'label': 'Rant',       'emoji': '😤', 'color': AppTheme.rantColor},
    {'label': 'Motivation', 'emoji': '✨', 'color': AppTheme.motivationColor},
  ];

  @override
  void dispose() {
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source:       ImageSource.gallery,
      maxWidth:     1080,
      imageQuality: 80,
    );
    if (picked == null) return;
    _pickedFile = picked;
    if (kIsWeb) {
      final bytes = await picked.readAsBytes();
      setState(() => _imageBytes = bytes);
    } else {
      setState(() => _imageFile = File(picked.path));
    }
  }

  void _clearImage() {
    setState(() {
      _pickedFile = null;
      _imageFile  = null;
      _imageBytes = null;
    });
  }

  bool get _hasImage => _pickedFile != null;

  String _friendlyError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('unavailable') ||
        msg.contains('offline') ||
        msg.contains('network') ||
        msg.contains('failed to get') ||
        msg.contains('client is offline')) {
      return 'No internet — your post will sync when you\'re back online.';
    }
    return 'Something went wrong. Please try again.';
  }

  Future<void> _handlePost() async {
    final content = _contentCtrl.text.trim();
    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.info_outline_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text('Please write something first.',
                style: TextStyle(fontWeight: FontWeight.w500)),
          ]),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.primaryStart,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md)),
          margin: const EdgeInsets.all(16),
        ),
      );
      return;
    }

    setState(() => _isPosting = true);
    FocusScope.of(context).unfocus();

    try {
      final uid  = FirebaseAuth.instance.currentUser?.uid ?? '';
      final user = await _userService.fetchUser(uid);

      await _postService.createPost(
        authorUid:      uid,
        content:        content,
        mood:           _selectedMood,
        authorUsername: user?.username ?? 'User',
        authorPhotoUrl: user?.photoUrl ?? '',
        isAnonymous:    _isAnonymous,
        autoDelete24h:  _autoDelete24h,
        circleOnly:     _circleOnly,
        imageFile:      kIsWeb ? null : _imageFile,
        imageBytes:     kIsWeb ? _imageBytes : null,
        imageFileName:  _pickedFile?.name,
      );

      if (!mounted) return;

      _contentCtrl.clear();
      setState(() {
        _pickedFile    = null;
        _imageFile     = null;
        _imageBytes    = null;
        _isAnonymous   = false;
        _autoDelete24h = false;
        _circleOnly    = false;
        _selectedMood  = 'Happy';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_rounded, color: Colors.white),
            SizedBox(width: 10),
            Text('Post shared! 🎉',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ]),
          backgroundColor: const Color(0xFF22C55E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 3),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final isOffline = e.toString().toLowerCase().contains('unavailable') ||
          e.toString().toLowerCase().contains('offline') ||
          e.toString().toLowerCase().contains('client is offline');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(children: [
            Icon(isOffline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
                color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(_friendlyError(e),
                  style: const TextStyle(color: Colors.white)),
            ),
          ]),
          backgroundColor: isOffline ? Colors.orange : Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md)),
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  Widget _buildImagePreview() {
    Widget imageWidget;
    if (kIsWeb && _imageBytes != null) {
      imageWidget = Image.memory(_imageBytes!, fit: BoxFit.cover);
    } else if (_imageFile != null) {
      imageWidget = Image.file(_imageFile!, fit: BoxFit.cover);
    } else {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: SizedBox(
            height: 200,
            width: double.infinity,
            child: imageWidget,
          ),
        ),
        Positioned(
          top: 10, right: 10,
          child: GestureDetector(
            onTap: _clearImage,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.65),
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(6),
              child: const Icon(Icons.close_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg      = AppTheme.adaptiveBg(context);
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);
    final inputBg = AppTheme.adaptiveInputFill(context);
    final cardBg  = AppTheme.adaptiveCard(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: AppTheme.adaptiveCard(context),
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Close',
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('New Post',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _isPosting
                ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5))
                : TextButton(
              onPressed: _handlePost,
              style: TextButton.styleFrom(
                backgroundColor:
                AppTheme.primaryStart.withOpacity(0.10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
              ),
              child: const Text(
                'Post',
                style: TextStyle(
                  color: AppTheme.primaryStart,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Mood selector ──────────────────────────────
                Text('How are you feeling?',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: textCol,
                        fontFamily: 'Poppins')),
                const SizedBox(height: 10),
                Row(
                  children: _moods.map((m) {
                    final selected = _selectedMood == m['label'];
                    final moodColor = m['color'] as Color;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(
                                () => _selectedMood = m['label'] as String),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? moodColor.withOpacity(0.14)
                                : cardBg,
                            borderRadius:
                            BorderRadius.circular(AppRadius.lg),
                            border: Border.all(
                              color: selected
                                  ? moodColor.withOpacity(0.5)
                                  : AppTheme.adaptiveBorder(context),
                              width: selected ? 1.5 : 1,
                            ),
                            boxShadow: selected
                                ? [
                              BoxShadow(
                                color: moodColor.withOpacity(0.15),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ]
                                : AppShadow.xs,
                          ),
                          child: Column(
                            children: [
                              Text(
                                m['emoji'] as String,
                                style: TextStyle(
                                    fontSize: selected ? 26 : 22),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m['label'] as String,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected ? moodColor : subCol,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: AppSpacing.xl),

                // ── Content text field ─────────────────────────
                TextField(
                  controller: _contentCtrl,
                  maxLines: 7,
                  maxLength: 500,
                  style: TextStyle(
                      color: textCol, fontSize: 15, height: 1.55),
                  decoration: InputDecoration(
                    hintText: "What's on your mind?",
                    hintStyle: TextStyle(color: subCol, fontSize: 15),
                    fillColor: inputBg,
                    filled: true,
                    counterStyle:
                    TextStyle(color: subCol, fontSize: 11),
                    border: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(AppRadius.lg),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(AppRadius.lg),
                      borderSide: BorderSide(
                          color: AppTheme.adaptiveBorder(context),
                          width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius:
                      BorderRadius.circular(AppRadius.lg),
                      borderSide: const BorderSide(
                          color: AppTheme.primaryStart, width: 1.5),
                    ),
                  ),
                ),

                // ── Image preview ──────────────────────────────
                if (_hasImage) ...[
                  const SizedBox(height: AppSpacing.md),
                  _buildImagePreview(),
                ],

                // ── Add image button ───────────────────────────
                if (!_hasImage) ...[
                  const SizedBox(height: AppSpacing.xs),
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      decoration: BoxDecoration(
                        color: inputBg,
                        borderRadius:
                        BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: AppTheme.adaptiveBorder(context),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined,
                              size: 18,
                              color: AppTheme.primaryStart),
                          const SizedBox(width: 8),
                          Text('Add Image',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryStart,
                                fontFamily: 'Poppins',
                              )),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.xl),

                // ── Options card ───────────────────────────────
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    boxShadow: AppShadow.xs,
                    border: Border.all(
                        color: AppTheme.adaptiveBorder(context), width: 1),
                  ),
                  child: Column(
                    children: [
                      _ToggleOption(
                        icon: Icons.person_off_outlined,
                        iconColor: const Color(0xFF8B5CF6),
                        title: 'Anonymous',
                        subtitle: 'Hide your name',
                        value: _isAnonymous,
                        onChanged: (v) =>
                            setState(() => _isAnonymous = v),
                        isFirst: true,
                      ),
                      Divider(
                          height: 1,
                          color: AppTheme.adaptiveBorder(context)),
                      _ToggleOption(
                        icon: Icons.group_outlined,
                        iconColor: const Color(0xFF3B82F6),
                        title: 'Circle Only',
                        subtitle: 'Only your circle sees this',
                        value: _circleOnly,
                        onChanged: (v) =>
                            setState(() => _circleOnly = v),
                      ),
                      Divider(
                          height: 1,
                          color: AppTheme.adaptiveBorder(context)),
                      _ToggleOption(
                        icon: Icons.timer_outlined,
                        iconColor: Colors.orange,
                        title: 'Auto-delete in 24h',
                        subtitle: 'Post disappears tomorrow',
                        value: _autoDelete24h,
                        onChanged: (v) =>
                            setState(() => _autoDelete24h = v),
                        isLast: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xxl),

                GradientButton(
                  label:     'Share Post',
                  onPressed: _isPosting ? null : _handlePost,
                  isLoading: _isPosting,
                  icon:      Icons.send_rounded,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Toggle option row ─────────────────────────────────────────
class _ToggleOption extends StatelessWidget {
  final IconData icon;
  final Color    iconColor;
  final String   title;
  final String   subtitle;
  final bool     value;
  final Function(bool) onChanged;
  final bool     isFirst;
  final bool     isLast;

  const _ToggleOption({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.isFirst = false,
    this.isLast  = false,
  });

  @override
  Widget build(BuildContext context) {
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);

    final radius = BorderRadius.vertical(
      top:    isFirst ? const Radius.circular(AppRadius.lg) : Radius.zero,
      bottom: isLast  ? const Radius.circular(AppRadius.lg) : Radius.zero,
    );

    return ClipRRect(
      borderRadius: radius,
      child: SwitchListTile(
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        secondary: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        title: Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: textCol,
                fontFamily: 'Poppins')),
        subtitle: Text(subtitle,
            style: TextStyle(
                fontSize: 12,
                color: subCol,
                fontFamily: 'Poppins')),
        value: value,
        onChanged: onChanged,
        activeColor: AppTheme.primaryStart,
      ),
    );
  }
}