import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Proximity badge - abstract distance labels (not exact meters)
class ProximityBadge extends StatelessWidget {
  final double distanceMeters;
  final bool compact;

  const ProximityBadge({
    super.key,
    required this.distanceMeters,
    this.compact = false,
  });

  String _getProximityLabel() {
    if (distanceMeters <= 5) {
      return 'Right here';
    } else if (distanceMeters <= 10) {
      return 'Very close';
    } else if (distanceMeters <= 15) {
      return 'Close by';
    } else if (distanceMeters <= 20) {
      return 'Nearby';
    } else {
      return 'Around';
    }
  }

  IconData _getProximityIcon() {
    if (distanceMeters <= 10) {
      return Icons.location_on_rounded;
    } else if (distanceMeters <= 20) {
      return Icons.near_me_rounded;
    } else {
      return Icons.explore_rounded;
    }
  }

  Color _getProximityColor() {
    if (distanceMeters <= 10) {
      return AppColors.success;
    } else if (distanceMeters <= 20) {
      return AppColors.accent;
    } else {
      return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _getProximityColor();
    final label = _getProximityLabel();
    final icon = _getProximityIcon();

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(AppRadius.round),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTypography.labelMedium.copyWith(
                  color: isDark ? AppColors.white : AppColors.grey900,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Active now',
                style: AppTypography.labelSmall.copyWith(
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Animated proximity ring
class ProximityRing extends StatefulWidget {
  final double distanceMeters;
  final double size;

  const ProximityRing({
    super.key,
    required this.distanceMeters,
    this.size = 100,
  });

  @override
  State<ProximityRing> createState() => _ProximityRingState();
}

class _ProximityRingState extends State<ProximityRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getColor() {
    if (widget.distanceMeters <= 10) {
      return AppColors.success;
    } else if (widget.distanceMeters <= 20) {
      return AppColors.accent;
    } else {
      return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColor();

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer pulse ring
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: 0.8 + (_controller.value * 0.4),
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: color.withOpacity(0.3 * (1 - _controller.value)),
                      width: 2,
                    ),
                  ),
                ),
              );
            },
          ),
          // Inner ring
          Container(
            width: widget.size * 0.7,
            height: widget.size * 0.7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.1),
              border: Border.all(
                color: color.withOpacity(0.3),
                width: 2,
              ),
            ),
          ),
          // Center dot
          Container(
            width: widget.size * 0.2,
            height: widget.size * 0.2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
