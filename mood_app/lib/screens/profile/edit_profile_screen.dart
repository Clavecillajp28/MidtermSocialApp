// ─────────────────────────────────────────────────────────────
// lib/screens/profile/edit_profile_screen.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/user_model.dart';
import '../../services/user_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class EditProfileScreen extends StatefulWidget {
  final UserModel user;
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _userService   = UserService();
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _bioCtrl;

  XFile?  _pickedImage;
  double? _uploadProgress;
  bool    _saving = false;

  @override
  void initState() {
    super.initState();
    _usernameCtrl = TextEditingController(text: widget.user.username);
    _bioCtrl      = TextEditingController(text: widget.user.bio);
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source:       ImageSource.gallery,
      maxWidth:     512,
      maxHeight:    512,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _pickedImage = picked);
    }
  }

  Future<String> _uploadAvatar() async {
    final uid = widget.user.uid;
    final ref = FirebaseStorage.instance.ref('avatars/$uid/profile.jpg');

    UploadTask task;
    if (kIsWeb) {
      final bytes = await _pickedImage!.readAsBytes();
      task = ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    } else {
      task = ref.putFile(
          File(_pickedImage!.path),
          SettableMetadata(contentType: 'image/jpeg'));
    }

    task.snapshotEvents.listen((event) {
      if (mounted) {
        setState(() =>
        _uploadProgress = event.bytesTransferred / event.totalBytes);
      }
    });

    final snapshot = await task;
    return await snapshot.ref.getDownloadURL();
  }

  Future<void> _save() async {
    final username = _usernameCtrl.text.trim();
    final bio      = _bioCtrl.text.trim();

    if (username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Username cannot be empty.')),
      );
      return;
    }

    setState(() {
      _saving         = true;
      _uploadProgress = _pickedImage != null ? 0.0 : null;
    });

    try {
      String? photoUrl;
      if (_pickedImage != null) {
        photoUrl = await _uploadAvatar();
      }

      await _userService.updateProfile(
        uid:      widget.user.uid,
        username: username,
        bio:      bio,
        photoUrl: photoUrl,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_rounded, color: Colors.white),
              SizedBox(width: 8),
              Text('Profile updated!',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ]),
            backgroundColor: const Color(0xFF22C55E),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md)),
            margin: const EdgeInsets.all(16),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Save failed: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving         = false;
          _uploadProgress = null;
        });
      }
    }
  }

  Widget _buildAvatarSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget avatarWidget;
    if (_pickedImage != null) {
      avatarWidget = CircleAvatar(
        radius: 52,
        backgroundColor: AppTheme.primaryStart.withOpacity(0.85),
        backgroundImage: kIsWeb ? null : FileImage(File(_pickedImage!.path)),
        child: kIsWeb
            ? FutureBuilder<List<int>>(
          future: _pickedImage!.readAsBytes().then((b) => b.toList()),
          builder: (_, snap) => snap.hasData
              ? ClipOval(
            child: Image.memory(
              snap.data as dynamic,
              width: 104,
              height: 104,
              fit: BoxFit.cover,
            ),
          )
              : const CircularProgressIndicator(),
        )
            : null,
      );
    } else {
      avatarWidget = UserAvatar(
        photoUrl: widget.user.photoUrl,
        username: widget.user.username,
        radius: 52,
      );
    }

    return Column(
      children: [
        GestureDetector(
          onTap: _saving ? null : _pickImage,
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              // Avatar with gradient ring
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppTheme.darkBackground
                        : Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: avatarWidget,
                ),
              ),
              // Camera badge
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradientDiag,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? AppTheme.darkBackground
                        : Colors.white,
                    width: 2,
                  ),
                  boxShadow: AppShadow.sm,
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    size: 16, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Tap to change photo',
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.adaptiveSubText(context),
            fontFamily: 'Poppins',
          ),
        ),

        // Upload progress
        if (_uploadProgress != null) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: 220,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: LinearProgressIndicator(
                    value: _uploadProgress,
                    minHeight: 6,
                    backgroundColor:
                    AppTheme.adaptiveBorder(context),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryStart),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Uploading… ${((_uploadProgress ?? 0) * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.adaptiveSubText(context),
                      fontFamily: 'Poppins'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textCol = AppTheme.adaptiveText(context);
    final subCol  = AppTheme.adaptiveSubText(context);
    final inputBg = AppTheme.adaptiveInputFill(context);
    final bg      = AppTheme.adaptiveBg(context);
    final cardBg  = AppTheme.adaptiveCard(context);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: cardBg,
        title: const Text('Edit Profile',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _saving
                ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: AppTheme.primaryStart))
                : TextButton(
              onPressed: _save,
              style: TextButton.styleFrom(
                backgroundColor:
                AppTheme.primaryStart.withOpacity(0.10),
                shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(AppRadius.md)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
              ),
              child: const Text(
                'Save',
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
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Avatar ──────────────────────────────────────
                Center(child: _buildAvatarSection()),
                const SizedBox(height: AppSpacing.xxxl),

                // ── Username ─────────────────────────────────────
                Container(
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    boxShadow: AppShadow.xs,
                    border: Border.all(
                        color: AppTheme.adaptiveBorder(context), width: 1),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FieldLabel('Username'),
                      TextField(
                        controller: _usernameCtrl,
                        style: TextStyle(color: textCol, fontSize: 14),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: inputBg,
                          prefixIcon: const Icon(
                              Icons.alternate_email_rounded, size: 18),
                          border: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(AppRadius.input),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(AppRadius.input),
                            borderSide: BorderSide(
                                color: AppTheme.adaptiveBorder(context),
                                width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(AppRadius.input),
                            borderSide: const BorderSide(
                                color: AppTheme.primaryStart, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      FieldLabel('Bio'),
                      TextField(
                        controller: _bioCtrl,
                        style: TextStyle(color: textCol, fontSize: 14),
                        maxLines: 4,
                        maxLength: 150,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: inputBg,
                          counterStyle:
                          TextStyle(color: subCol, fontSize: 11),
                          hintText: 'Tell the world about yourself…',
                          hintStyle:
                          TextStyle(color: subCol, fontSize: 13),
                          border: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(AppRadius.input),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(AppRadius.input),
                            borderSide: BorderSide(
                                color: AppTheme.adaptiveBorder(context),
                                width: 1),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(AppRadius.input),
                            borderSide: const BorderSide(
                                color: AppTheme.primaryStart, width: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.xxxl),

                GradientButton(
                  label:     'Save Changes',
                  onPressed: _saving ? null : _save,
                  isLoading: _saving,
                  icon:      Icons.check_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}