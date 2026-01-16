import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Audio meme pill widget with playback visualization
class MemePill extends StatefulWidget {
  final String title;
  final String? category;
  final Duration duration;
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback? onTap;
  final Color? accentColor;

  const MemePill({
    super.key,
    required this.title,
    this.category,
    required this.duration,
    this.isPlaying = false,
    this.isLoading = false,
    this.onTap,
    this.accentColor,
  });

  @override
  State<MemePill> createState() => _MemePillState();
}

class _MemePillState extends State<MemePill>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppDurations.fast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: AppCurves.smooth),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final seconds = duration.inSeconds;
    return '${seconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.accentColor ?? AppColors.accent;

    return GestureDetector(
      onTapDown: (_) {
        _controller.forward();
        HapticFeedback.lightImpact();
      },
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: AnimatedContainer(
              duration: AppDurations.fast,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: widget.isPlaying
                    ? accent.withOpacity(0.15)
                    : (isDark ? AppColors.darkCard : AppColors.grey100),
                borderRadius: BorderRadius.circular(AppRadius.round),
                border: Border.all(
                  color: widget.isPlaying
                      ? accent.withOpacity(0.3)
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Play/Loading indicator
                  if (widget.isLoading)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(accent),
                      ),
                    )
                  else if (widget.isPlaying)
                    _AudioWaveform(color: accent)
                  else
                    Icon(
                      Icons.play_arrow_rounded,
                      size: 16,
                      color: isDark ? AppColors.white : AppColors.grey700,
                    ),
                  const SizedBox(width: 8),
                  // Title
                  Text(
                    widget.title,
                    style: AppTypography.labelMedium.copyWith(
                      color: isDark ? AppColors.white : AppColors.grey900,
                      fontWeight:
                          widget.isPlaying ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Duration
                  Text(
                    _formatDuration(widget.duration),
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.grey500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Animated audio waveform
class _AudioWaveform extends StatefulWidget {
  final Color color;

  const _AudioWaveform({required this.color});

  @override
  State<_AudioWaveform> createState() => _AudioWaveformState();
}

class _AudioWaveformState extends State<_AudioWaveform>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 16,
      height: 16,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(3, (index) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final delay = index * 0.2;
              final progress =
                  ((_controller.value + delay) % 1.0 * 2 - 1).abs();
              return Container(
                width: 2,
                height: 4 + progress * 8,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(1),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

/// Meme category chip
class MemeCategoryChip extends StatelessWidget {
  final String category;
  final bool isSelected;
  final VoidCallback? onTap;

  const MemeCategoryChip({
    super.key,
    required this.category,
    this.isSelected = false,
    this.onTap,
  });

  Color _getCategoryColor() {
    switch (category.toLowerCase()) {
      case 'answer':
        return AppColors.success;
      case 'deflect':
        return AppColors.warning;
      case 'playful':
        return AppColors.accent;
      case 'dramatic':
        return AppColors.error;
      default:
        return AppColors.grey500;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _getCategoryColor();

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.15)
              : (isDark ? AppColors.darkCard : AppColors.grey100),
          borderRadius: BorderRadius.circular(AppRadius.round),
          border: Border.all(
            color: isSelected ? color.withOpacity(0.4) : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          category,
          style: AppTypography.labelMedium.copyWith(
            color: isSelected
                ? color
                : (isDark ? AppColors.grey400 : AppColors.grey600),
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Large meme card for picker
class MemeCard extends StatefulWidget {
  final String title;
  final String category;
  final Duration duration;
  final bool isPlaying;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;

  const MemeCard({
    super.key,
    required this.title,
    required this.category,
    required this.duration,
    this.isPlaying = false,
    this.isSelected = false,
    this.onTap,
    this.onPlay,
  });

  @override
  State<MemeCard> createState() => _MemeCardState();
}

class _MemeCardState extends State<MemeCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppDurations.fast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _controller, curve: AppCurves.smooth),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getCategoryColor() {
    switch (widget.category.toLowerCase()) {
      case 'answer':
        return AppColors.success;
      case 'deflect':
        return AppColors.warning;
      case 'playful':
        return AppColors.accent;
      case 'dramatic':
        return AppColors.error;
      default:
        return AppColors.grey500;
    }
  }

  String _formatDuration(Duration duration) {
    final seconds = duration.inSeconds;
    return '${seconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categoryColor = _getCategoryColor();

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: AnimatedContainer(
              duration: AppDurations.fast,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: widget.isSelected
                    ? AppColors.accent.withOpacity(0.1)
                    : (isDark ? AppColors.darkCard : AppColors.white),
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: widget.isSelected
                      ? AppColors.accent
                      : (isDark ? AppColors.darkBorder : AppColors.grey200),
                  width: widget.isSelected ? 2 : 1,
                ),
                boxShadow: widget.isSelected ? AppShadows.glow : AppShadows.soft,
              ),
              child: Row(
                children: [
                  // Play button
                  GestureDetector(
                    onTap: widget.onPlay,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: widget.isPlaying
                            ? categoryColor
                            : categoryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: widget.isPlaying
                          ? _AudioWaveform(color: AppColors.white)
                          : Icon(
                              Icons.play_arrow_rounded,
                              color: widget.isPlaying
                                  ? AppColors.white
                                  : categoryColor,
                              size: 24,
                            ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppColors.white : AppColors.grey900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: categoryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                widget.category,
                                style: AppTypography.labelSmall.copyWith(
                                  color: categoryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatDuration(widget.duration),
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.grey500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Selected indicator
                  if (widget.isSelected)
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: AppColors.white,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
