import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/proximity_badge.dart';
import '../../../../core/widgets/meme_pill.dart';
import '../../../../services/presence/presence_service.dart';
import '../../../../services/payments/payments_service.dart';
import '../../../../routing/app_router.dart';
import '../../../signals/domain/signal_service.dart';

/// User detail bottom sheet
class UserDetailSheet extends ConsumerStatefulWidget {
  final NearbyUser user;

  const UserDetailSheet({super.key, required this.user});

  @override
  ConsumerState<UserDetailSheet> createState() => _UserDetailSheetState();
}

class _UserDetailSheetState extends ConsumerState<UserDetailSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _showSignalOptions = false;
  bool _isSending = false;
  String? _selectedMemeId;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppDurations.normal,
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: AppCurves.smooth),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendSignal({int? delayMinutes}) async {
    if (_isSending) return;

    setState(() => _isSending = true);
    HapticFeedback.mediumImpact();

    try {
      await ref.read(signalServiceProvider).sendSignal(
            toUid: widget.user.uid,
            delayMinutes: delayMinutes,
            memeId: _selectedMemeId,
          );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(delayMinutes != null
                ? 'Signal scheduled to send in $delayMinutes minutes'
                : 'Signal sent!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send signal'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _showPaywall() {
    context.push(Routes.paywall);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final credits = ref.watch(userCreditsProvider);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Container(
              margin: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.xxl),
                boxShadow: AppShadows.large,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.grey700 : AppColors.grey300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  // Content
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      children: [
                        // Avatar
                        Avatar(
                          imageUrl: widget.user.photoUrl,
                          name: widget.user.name,
                          size: 100,
                          isOnline: true,
                          showOnlineIndicator: true,
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Name & Age
                        Text(
                          '${widget.user.name}, ${widget.user.age}',
                          style: AppTypography.headlineLarge.copyWith(
                            color: isDark ? AppColors.white : AppColors.grey900,
                          ),
                        ),

                        const SizedBox(height: AppSpacing.sm),

                        // Proximity badge
                        ProximityBadge(distanceMeters: widget.user.distance),

                        // Bio
                        if (widget.user.bio != null &&
                            widget.user.bio!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            widget.user.bio!,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.grey500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],

                        const SizedBox(height: AppSpacing.xxl),

                        // Signal options
                        if (_showSignalOptions)
                          _SignalOptions(
                            credits: credits,
                            isSending: _isSending,
                            onSendNow: () => _sendSignal(),
                            onSendDelayed: (minutes) {
                              if (credits >= FeatureCosts.delayedSend) {
                                _sendSignal(delayMinutes: minutes);
                              } else {
                                _showPaywall();
                              }
                            },
                            onCancel: () =>
                                setState(() => _showSignalOptions = false),
                          )
                        else
                          Column(
                            children: [
                              // Add voice meme option
                              _MemeAttachOption(
                                selectedMemeId: _selectedMemeId,
                                onMemeSelected: (id) =>
                                    setState(() => _selectedMemeId = id),
                              ),

                              const SizedBox(height: AppSpacing.lg),

                              // Send signal button
                              PremiumButton(
                                label: 'Send signal',
                                onPressed: () =>
                                    setState(() => _showSignalOptions = true),
                                icon: Icons.favorite_rounded,
                                width: double.infinity,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Signal sending options
class _SignalOptions extends StatelessWidget {
  final int credits;
  final bool isSending;
  final VoidCallback onSendNow;
  final Function(int) onSendDelayed;
  final VoidCallback onCancel;

  const _SignalOptions({
    required this.credits,
    required this.isSending,
    required this.onSendNow,
    required this.onSendDelayed,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Send now (free)
        _SignalOptionTile(
          title: 'Send now',
          subtitle: 'Free',
          icon: Icons.send_rounded,
          onTap: isSending ? null : onSendNow,
          isLoading: isSending,
        ),

        const SizedBox(height: AppSpacing.md),

        // Delayed options (premium)
        _SignalOptionTile(
          title: 'Send in 5 minutes',
          subtitle: '1 credit',
          icon: Icons.schedule_rounded,
          isPremium: true,
          isLocked: credits < 1,
          onTap: () => onSendDelayed(5),
        ),

        const SizedBox(height: AppSpacing.sm),

        _SignalOptionTile(
          title: 'Send in 20 minutes',
          subtitle: '1 credit',
          icon: Icons.schedule_rounded,
          isPremium: true,
          isLocked: credits < 1,
          onTap: () => onSendDelayed(20),
        ),

        const SizedBox(height: AppSpacing.sm),

        _SignalOptionTile(
          title: 'Send in 60 minutes',
          subtitle: '1 credit',
          icon: Icons.schedule_rounded,
          isPremium: true,
          isLocked: credits < 1,
          onTap: () => onSendDelayed(60),
        ),

        const SizedBox(height: AppSpacing.lg),

        // Cancel
        TextButton(
          onPressed: onCancel,
          child: Text(
            'Cancel',
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.grey500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Signal option tile
class _SignalOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isPremium;
  final bool isLocked;
  final bool isLoading;
  final VoidCallback? onTap;

  const _SignalOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.isPremium = false,
    this.isLocked = false,
    this.isLoading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: isPremium
              ? Border.all(
                  color: AppColors.gold.withOpacity(0.3),
                  width: 1,
                )
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isPremium
                    ? AppColors.gold.withOpacity(0.15)
                    : AppColors.accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.accent),
                      ),
                    )
                  : Icon(
                      icon,
                      size: 20,
                      color: isPremium ? AppColors.gold : AppColors.accent,
                    ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.labelLarge.copyWith(
                      color: isDark ? AppColors.white : AppColors.grey900,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: AppTypography.labelSmall.copyWith(
                      color: isPremium ? AppColors.gold : AppColors.grey500,
                    ),
                  ),
                ],
              ),
            ),
            if (isLocked)
              Icon(
                Icons.lock_rounded,
                size: 18,
                color: AppColors.grey400,
              ),
          ],
        ),
      ),
    );
  }
}

/// Meme attach option
class _MemeAttachOption extends StatelessWidget {
  final String? selectedMemeId;
  final Function(String?) onMemeSelected;

  const _MemeAttachOption({
    this.selectedMemeId,
    required this.onMemeSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () async {
        final result = await context.push<String>(Routes.memePicker);
        if (result != null) {
          onMemeSelected(result);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.grey50,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selectedMemeId != null
                ? AppColors.accent.withOpacity(0.5)
                : (isDark ? AppColors.darkBorder : AppColors.grey200),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selectedMemeId != null
                  ? Icons.check_circle_rounded
                  : Icons.music_note_rounded,
              size: 18,
              color: selectedMemeId != null ? AppColors.accent : AppColors.grey500,
            ),
            const SizedBox(width: 8),
            Text(
              selectedMemeId != null
                  ? 'Voice meme attached'
                  : 'Add voice meme (optional)',
              style: AppTypography.labelMedium.copyWith(
                color: selectedMemeId != null
                    ? AppColors.accent
                    : AppColors.grey500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
