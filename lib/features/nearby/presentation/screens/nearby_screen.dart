import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/proximity_badge.dart';
import '../../../../core/animations/fade_slide_animation.dart';
import '../../../../services/location/location_service.dart';
import '../../../../services/presence/presence_service.dart';
import '../../../../routing/app_router.dart';
import 'user_detail_sheet.dart';

/// Main nearby screen - heart of the app
class NearbyScreen extends ConsumerStatefulWidget {
  const NearbyScreen({super.key});

  @override
  ConsumerState<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends ConsumerState<NearbyScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final presenceController = ref.read(presenceControllerProvider.notifier);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // App going to background - go offline
      presenceController.goOffline();
    } else if (state == AppLifecycleState.resumed) {
      // App coming to foreground - location stream will resume
      final position = ref.read(locationStreamProvider).value;
      if (position != null) {
        presenceController.updatePosition(position);
      }
    }
  }

  void _showUserDetail(NearbyUser user) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => UserDetailSheet(user: user),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locationPermission = ref.watch(locationPermissionProvider);
    final nearbyUsersAsync = ref.watch(nearbyUsersProvider);

    // Update presence when location changes
    ref.listen(locationStreamProvider, (previous, next) {
      if (next.value != null) {
        ref.read(presenceControllerProvider.notifier).updatePosition(next.value!);
      }
    });

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.offWhite,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _NearbyHeader(onProfileTap: () => context.push(Routes.profile)),

            // Content
            Expanded(
              child: locationPermission.isLoading
                  ? const _LoadingState()
                  : !locationPermission.isGranted
                      ? LocationPermissionState(
                          onRequestPermission: () {
                            ref
                                .read(locationPermissionProvider.notifier)
                                .requestPermission();
                          },
                        )
                      : nearbyUsersAsync.when(
                          data: (users) {
                            if (users.isEmpty) {
                              return EmptyState.nearby();
                            }
                            return _NearbyUsersList(
                              users: users,
                              onUserTap: _showUserDetail,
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
      // Bottom navigation
      bottomNavigationBar: _BottomNav(),
    );
  }
}

/// Header with logo and profile
class _NearbyHeader extends StatelessWidget {
  final VoidCallback onProfileTap;

  const _NearbyHeader({required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          // Logo
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.accent, AppColors.accentSoft],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text(
                'IRL',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.white,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
          const Spacer(),
          // Active indicator
          const PulseIndicator(size: 10, color: AppColors.success),
          const SizedBox(width: 8),
          Text(
            'Active',
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.success,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          // Profile button
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.grey100,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.person_outline_rounded,
                color: isDark ? AppColors.white : AppColors.grey700,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Loading state with skeleton cards
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const NearbyCardSkeleton(),
          const SizedBox(height: AppSpacing.md),
          const NearbyCardSkeleton(),
          const SizedBox(height: AppSpacing.md),
          const NearbyCardSkeleton(),
        ],
      ),
    );
  }
}

/// Nearby users list with animated cards
class _NearbyUsersList extends StatelessWidget {
  final List<NearbyUser> users;
  final Function(NearbyUser) onUserTap;

  const _NearbyUsersList({
    required this.users,
    required this.onUserTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];
        return FadeSlideAnimation(
          index: index,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _NearbyUserCard(
              user: user,
              onTap: () => onUserTap(user),
            ),
          ),
        );
      },
    );
  }
}

/// Individual nearby user card
class _NearbyUserCard extends StatefulWidget {
  final NearbyUser user;
  final VoidCallback onTap;

  const _NearbyUserCard({
    required this.user,
    required this.onTap,
  });

  @override
  State<_NearbyUserCard> createState() => _NearbyUserCardState();
}

class _NearbyUserCardState extends State<_NearbyUserCard>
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
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.98).animate(
      CurvedAnimation(parent: _controller, curve: AppCurves.smooth),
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

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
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
                border: widget.user.hasPriorityBoost
                    ? Border.all(
                        color: AppColors.gold.withOpacity(0.5),
                        width: 2,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  // Avatar with online indicator
                  Avatar(
                    imageUrl: widget.user.photoUrl,
                    name: widget.user.name,
                    size: 64,
                    isOnline: true,
                    showOnlineIndicator: true,
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  // User info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${widget.user.name}, ${widget.user.age}',
                              style: AppTypography.headlineSmall.copyWith(
                                color:
                                    isDark ? AppColors.white : AppColors.grey900,
                              ),
                            ),
                            if (widget.user.hasPriorityBoost) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.bolt_rounded,
                                size: 18,
                                color: AppColors.gold,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        ProximityBadge(
                          distanceMeters: widget.user.distance,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                  // Chevron
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.grey400,
                    size: 24,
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

/// Bottom navigation bar
class _BottomNav extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.grey200,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(
              icon: Icons.explore_rounded,
              label: 'Nearby',
              isActive: true,
              onTap: () {},
            ),
            _NavItem(
              icon: Icons.notifications_outlined,
              label: 'Signals',
              isActive: false,
              onTap: () => context.push(Routes.signals),
            ),
            _NavItem(
              icon: Icons.chat_bubble_outline_rounded,
              label: 'Matches',
              isActive: false,
              onTap: () => context.push(Routes.matches),
            ),
          ],
        ),
      ),
    );
  }
}

/// Navigation item
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isActive
        ? AppColors.accent
        : (isDark ? AppColors.grey500 : AppColors.grey600);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: color,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
