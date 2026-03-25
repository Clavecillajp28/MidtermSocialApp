// ─────────────────────────────────────────────────────────────
// lib/widgets/app_widgets.dart  ── REFACTORED
// ─────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../models/post_model.dart';
import '../theme/app_theme.dart';

// ═══════════════════════════════════════════════════════════
// GRADIENT BUTTON  — animated press, full-width
// ═══════════════════════════════════════════════════════════
class GradientButton extends StatefulWidget {
  final String        label;
  final VoidCallback? onPressed;
  final bool          isLoading;
  final double        height;
  final IconData?     icon;

  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.height = 52,
    this.icon,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      reverseDuration: const Duration(milliseconds: 180),
      lowerBound: 0,
      upperBound: 1,
    );
    _scale = Tween<double>(begin: 1.0, end: 0.965).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTapDown(_) {
    if (!widget.isLoading && widget.onPressed != null) _ctrl.forward();
  }

  void _onTapUp(_) => _ctrl.reverse();
  void _onTapCancel() => _ctrl.reverse();

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.isLoading && widget.onPressed != null;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: enabled ? widget.onPressed : null,
      child: AnimatedBuilder(
        animation: _scale,
        builder: (_, child) =>
            Transform.scale(scale: _scale.value, child: child),
        child: SizedBox(
          width: double.infinity,
          height: widget.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: enabled
                  ? AppTheme.primaryGradient
                  : const LinearGradient(
                  colors: [Color(0xFFD1D5DB), Color(0xFFD1D5DB)]),
              borderRadius: BorderRadius.circular(AppRadius.button),
              boxShadow: enabled
                  ? AppShadow.primaryGlow(AppTheme.primaryStart)
                  : null,
            ),
            child: Center(
              child: widget.isLoading
                  ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
                  : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    widget.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0.3,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// MOOD CHIP
// ═══════════════════════════════════════════════════════════
class MoodChip extends StatelessWidget {
  final String mood;
  final bool   large;

  const MoodChip({super.key, required this.mood, this.large = false});

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.moodColor(mood);
    final emoji = AppTheme.moodEmoji(mood);

    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: large ? 12 : 10, vertical: large ? 5 : 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withOpacity(0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: TextStyle(fontSize: large ? 14 : 12)),
          const SizedBox(width: 5),
          Text(
            mood,
            style: TextStyle(
              color: color,
              fontSize: large ? 13 : 11.5,
              fontWeight: FontWeight.w700,
              fontFamily: 'Poppins',
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// USER AVATAR  — gradient ring for own user
// ═══════════════════════════════════════════════════════════
class UserAvatar extends StatelessWidget {
  final String photoUrl;
  final String username;
  final double radius;
  final bool   showRing;

  const UserAvatar({
    super.key,
    required this.photoUrl,
    required this.username,
    this.radius = 20,
    this.showRing = false,
  });

  @override
  Widget build(BuildContext context) {
    final initial = username.isNotEmpty ? username[0].toUpperCase() : '?';

    Widget avatar = CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.primaryStart.withOpacity(0.85),
      backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
      child: photoUrl.isEmpty
          ? Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.75,
          fontWeight: FontWeight.bold,
          fontFamily: 'Poppins',
        ),
      )
          : null,
    );

    if (!showRing) return avatar;

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        shape: BoxShape.circle,
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: avatar,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// POST CARD  — redesigned with mood accent bar
// ═══════════════════════════════════════════════════════════
class PostCard extends StatelessWidget {
  final PostModel     post;
  final VoidCallback  onReact;
  final VoidCallback  onComment;
  final VoidCallback? onRepost;
  final String        currentUserUid;
  final VoidCallback? onAuthorTap;

  const PostCard({
    super.key,
    required this.post,
    required this.onReact,
    required this.onComment,
    required this.onRepost,
    required this.currentUserUid,
    this.onAuthorTap,
  });

  @override
  Widget build(BuildContext context) {
    final timeText   = timeago.format(post.createdAt);
    final hasReacted = post.reactedBy.contains(currentUserUid);
    final moodColor  = AppTheme.moodColor(post.mood);

    final cardColor = AppTheme.adaptiveCard(context);
    final textColor = AppTheme.adaptiveText(context);
    final subColor  = AppTheme.adaptiveSubText(context);
    final borderCol = AppTheme.adaptiveBorder(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadow.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Mood accent bar (left) ─────────────────────────
              Container(
                width: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      moodColor,
                      moodColor.withOpacity(0.55),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              // ── Card content ───────────────────────────────────
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header ─────────────────────────────────
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: onAuthorTap,
                            child: UserAvatar(
                              photoUrl: post.authorPhotoUrl,
                              username: post.authorUsername,
                              radius: 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: GestureDetector(
                                        onTap: onAuthorTap,
                                        child: Text(
                                          post.authorUsername,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: textColor,
                                            fontFamily: 'Poppins',
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    if (post.isRepost) ...[
                                      const SizedBox(width: 5),
                                      Icon(Icons.repeat,
                                          size: 12, color: subColor),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(Icons.access_time,
                                        size: 11, color: subColor),
                                    const SizedBox(width: 3),
                                    Text(
                                      timeText,
                                      style: TextStyle(
                                          fontSize: 11, color: subColor),
                                    ),
                                    if (post.autoDelete24h) ...[
                                      const SizedBox(width: 6),
                                      _SmallBadge(
                                        label: '24h',
                                        bg: Colors.orange.withOpacity(0.14),
                                        fg: Colors.orange,
                                      ),
                                    ],
                                    if (post.circleOnly) ...[
                                      const SizedBox(width: 6),
                                      _SmallBadge(
                                        label: '🔒 Circle',
                                        bg: AppTheme.primaryStart
                                            .withOpacity(0.10),
                                        fg: AppTheme.primaryStart,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // Mood chip on top-right
                          MoodChip(mood: post.mood),
                        ],
                      ),

                      // ── Content ────────────────────────────────
                      const SizedBox(height: 11),
                      Text(
                        post.content,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.55,
                          color: textColor,
                          fontFamily: 'Poppins',
                        ),
                      ),

                      // ── Image ──────────────────────────────────
                      if (post.imageUrl.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius:
                          BorderRadius.circular(AppRadius.md),
                          child: Image.network(
                            post.imageUrl,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],

                      // ── Action row ─────────────────────────────
                      const SizedBox(height: 12),
                      Divider(height: 1, color: borderCol),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _HeartButton(
                            count:      post.reactCount,
                            hasReacted: hasReacted,
                            onTap:      onReact,
                          ),
                          _ActionButton(
                            icon:  Icons.chat_bubble_outline_rounded,
                            label: 'Comment',
                            count: post.commentCount,
                            color: subColor,
                            onTap: onComment,
                          ),
                          _ActionButton(
                            icon:  Icons.repeat_rounded,
                            label: 'Repost',
                            count: post.repostCount,
                            color: onRepost != null
                                ? subColor
                                : subColor.withOpacity(0.35),
                            onTap: onRepost,
                          ),
                        ],
                      ),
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

// ── Heart Reaction Button ─────────────────────────────────────
class _HeartButton extends StatelessWidget {
  final int          count;
  final bool         hasReacted;
  final VoidCallback onTap;

  const _HeartButton({
    required this.count,
    required this.hasReacted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final subColor = AppTheme.adaptiveSubText(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: child,
              ),
              child: Icon(
                hasReacted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 18,
                color:
                hasReacted ? const Color(0xFFFF4060) : subColor,
                key: ValueKey(hasReacted),
              ),
            ),
            const SizedBox(width: 5),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                hasReacted ? FontWeight.w700 : FontWeight.normal,
                color:
                hasReacted ? const Color(0xFFFF4060) : subColor,
                fontFamily: 'Poppins',
              ),
              child: Text(count > 0 ? '$count' : 'Like'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Generic action button ─────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final IconData      icon;
  final String        label;
  final int           count;
  final Color         color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 5),
            Text(
              count > 0 ? '$count $label' : label,
              style: TextStyle(
                  fontSize: 12, color: color, fontFamily: 'Poppins'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Small inline badge ────────────────────────────────────────
class _SmallBadge extends StatelessWidget {
  final String label;
  final Color  bg;
  final Color  fg;

  const _SmallBadge({
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: fg,
          fontWeight: FontWeight.w700,
          fontFamily: 'Poppins',
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// EMPTY STATE  — consistent across all screens
// ═══════════════════════════════════════════════════════════
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String   title;
  final String?  subtitle;
  final Widget?  action;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final subCol = AppTheme.adaptiveSubText(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.primaryStart.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon,
                  size: 34, color: AppTheme.primaryStart.withOpacity(0.5)),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: subCol,
                fontFamily: 'Poppins',
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: subCol.withOpacity(0.7),
                  fontFamily: 'Poppins',
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.xl),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// APP CARD  — themed card container
// ═══════════════════════════════════════════════════════════
class AppCard extends StatelessWidget {
  final Widget       child;
  final EdgeInsets?  padding;
  final double?      borderRadius;
  final List<BoxShadow>? shadow;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.adaptiveCard(context),
        borderRadius:
        BorderRadius.circular(borderRadius ?? AppRadius.card),
        boxShadow: shadow ?? AppShadow.card,
      ),
      child: child,
    );
  }
}

// ═══════════════════════════════════════════════════════════
// FIELD LABEL  — consistent form labels
// ═══════════════════════════════════════════════════════════
class FieldLabel extends StatelessWidget {
  final String text;
  final bool required;

  const FieldLabel(this.text, {super.key, this.required = false});

  @override
  Widget build(BuildContext context) {
    final textCol = AppTheme.adaptiveText(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textCol,
              fontFamily: 'Poppins',
            ),
          ),
          if (required)
            const Text(' *',
                style: TextStyle(
                    color: AppTheme.rantColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// ERROR BANNER  — inline error with icon
// ═══════════════════════════════════════════════════════════
class ErrorBanner extends StatelessWidget {
  final String message;

  const ErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppTheme.rantColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border:
        Border.all(color: AppTheme.rantColor.withOpacity(0.25), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 16, color: AppTheme.rantColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppTheme.rantColor,
                fontSize: 13,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    );
  }
}