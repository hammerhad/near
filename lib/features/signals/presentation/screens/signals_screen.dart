import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/animations/fade_slide_animation.dart';
import '../../domain/signal_service.dart';
import '../../../../routing/app_router.dart';

/// Signals screen - incoming signals
class SignalsScreen extends ConsumerWidget {
  const SignalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final signalsAsync = ref.watch(incomingSignalsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : AppColors.grey100,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: isDark ? AppColors.white : AppColors.grey700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Signals',
                    style: AppTypography.headlineSmall.copyWith(
                      color: isDark ? AppColors.white : AppColors.grey900,
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(width: 44),
                ],
              ),
            ),

            // Content
            Expanded(
              child: signalsAsync.when(
                data: (signals) {
                  if (signals.isEmpty) {
                    return EmptyState.noSignals();
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: signals.length,
                    itemBuilder: (context, index) {
                      final signal = signals[index];
                      return FadeSlideAnimation(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: _SignalCard(signal: signal),
                        ),
                      );
                    },
                  );
                },
                loading: () => const _LoadingState(),
                error: (_, __) => const Center(
                  child: Text('Something went wrong'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading state
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const ProfileCardSkeleton(),
          const SizedBox(height: AppSpacing.md),
          const ProfileCardSkeleton(),
        ],
      ),
    );
  }
}

/// Signal card
class _SignalCard extends ConsumerStatefulWidget {
  final Signal signal;

  const _SignalCard({required this.signal});

  @override
  ConsumerState<_SignalCard> createState() => _SignalCardState();
}

class _SignalCardState extends ConsumerState<_SignalCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppDurations.fast,
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _controller, curve: AppCurves.smooth),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _acceptSignal() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    try {
      await ref.read(signalServiceProvider).acceptSignal(
            widget.signal.id,
            widget.signal.fromUid,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("It's a match!"),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Something went wrong'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _ignoreSignal() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    HapticFeedback.lightImpact();

    try {
      await ref.read(signalServiceProvider).ignoreSignal(widget.signal.id);
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profile = widget.signal.senderProfile;

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) => _controller.reverse(),
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                boxShadow: AppShadows.soft,
              ),
              child: Column(
                children: [
                  // Profile info
                  Row(
                    children: [
                      Avatar(
                        imageUrl: profile?['photoUrl'],
                        name: profile?['name'],
                        size: 64,
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${profile?['name'] ?? 'Someone'}, ${profile?['age'] ?? ''}',
                              style: AppTypography.headlineSmall.copyWith(
                                color:
                                    isDark ? AppColors.white : AppColors.grey900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Sent you a signal',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.accent,
                              ),
                            ),
                            if (widget.signal.memeId != null) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.music_note_rounded,
                                    size: 14,
                                    color: AppColors.grey500,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Includes voice meme',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: AppColors.grey500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Actions
                  Row(
                    children: [
                      // Ignore
                      Expanded(
                        child: GestureDetector(
                          onTap: _ignoreSignal,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  isDark ? AppColors.darkBorder : AppColors.grey100,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Center(
                              child: Text(
                                'Ignore',
                                style: AppTypography.labelLarge.copyWith(
                                  color: AppColors.grey500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      // Accept
                      Expanded(
                        flex: 2,
                        child: GestureDetector(
                          onTap: _acceptSignal,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              boxShadow: AppShadows.glow,
                            ),
                            child: Center(
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(
                                            AppColors.white),
                                      ),
                                    )
                                  : Text(
                                      'Accept',
                                      style: AppTypography.labelLarge.copyWith(
                                        color: AppColors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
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
