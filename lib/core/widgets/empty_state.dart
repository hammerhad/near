import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'premium_button.dart';

/// Premium calm empty state widget
class EmptyState extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? customIcon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isPremium;

  const EmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.customIcon,
    this.actionLabel,
    this.onAction,
    this.isPremium = false,
  });

  /// Factory for nearby empty state
  factory EmptyState.nearby() {
    return const EmptyState(
      title: 'No one close right now',
      subtitle: 'Stay a while — people come and go',
      icon: Icons.explore_outlined,
    );
  }

  /// Factory for no matches state
  factory EmptyState.noMatches() {
    return const EmptyState(
      title: 'No matches yet',
      subtitle: 'Send signals to people nearby',
      icon: Icons.favorite_outline_rounded,
    );
  }

  /// Factory for no signals state
  factory EmptyState.noSignals() {
    return const EmptyState(
      title: 'No signals yet',
      subtitle: 'Someone might reach out soon',
      icon: Icons.notifications_none_rounded,
    );
  }

  /// Factory for no messages state
  factory EmptyState.noMessages() {
    return const EmptyState(
      title: 'Start the conversation',
      subtitle: 'Say something memorable',
      icon: Icons.chat_bubble_outline_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon container
          if (customIcon != null)
            customIcon!
          else if (icon != null)
            _AnimatedIconContainer(
              icon: icon!,
              isPremium: isPremium,
            ),
          const SizedBox(height: AppSpacing.xl),
          // Title
          Text(
            title,
            style: AppTypography.headlineMedium.copyWith(
              color: isDark ? AppColors.white : AppColors.grey900,
            ),
            textAlign: TextAlign.center,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              subtitle!,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.grey500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.xl),
            PremiumButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: isPremium ? ButtonVariant.premium : ButtonVariant.primary,
            ),
          ],
        ],
      ),
    );
  }
}

/// Animated icon container with subtle breathing animation
class _AnimatedIconContainer extends StatefulWidget {
  final IconData icon;
  final bool isPremium;

  const _AnimatedIconContainer({
    required this.icon,
    this.isPremium = false,
  });

  @override
  State<_AnimatedIconContainer> createState() => _AnimatedIconContainerState();
}

class _AnimatedIconContainerState extends State<_AnimatedIconContainer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.5, end: 0.8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = widget.isPremium ? AppColors.gold : AppColors.accent;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.1),
              border: Border.all(
                color: color.withOpacity(_opacityAnimation.value * 0.3),
                width: 2,
              ),
            ),
            child: Icon(
              widget.icon,
              size: 44,
              color: color.withOpacity(_opacityAnimation.value),
            ),
          ),
        );
      },
    );
  }
}

/// Location permission empty state
class LocationPermissionState extends StatelessWidget {
  final VoidCallback onRequestPermission;

  const LocationPermissionState({
    super.key,
    required this.onRequestPermission,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Illustration
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.accent.withOpacity(0.2),
                  AppColors.accentSoft.withOpacity(0.1),
                ],
              ),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              size: 56,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // Title
          Text(
            'Enable location',
            style: AppTypography.headlineLarge.copyWith(
              color: isDark ? AppColors.white : AppColors.grey900,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          // Description
          Text(
            'IRL only works when you\'re close to others.\nWe\'ll never track you in the background.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.grey500,
              height: 1.6,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxl),
          // CTA
          PremiumButton(
            label: 'Allow location access',
            onPressed: onRequestPermission,
            icon: Icons.my_location_rounded,
            width: double.infinity,
          ),
          const SizedBox(height: AppSpacing.md),
          // Privacy note
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 16,
                color: AppColors.grey500,
              ),
              const SizedBox(width: 6),
              Text(
                'Foreground only • Never stored',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.grey500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
