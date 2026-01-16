import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/animations/fade_slide_animation.dart';
import '../../../../services/firebase/auth_service.dart';
import '../../../../services/firebase/firestore_service.dart';
import '../../../../services/payments/payments_service.dart';
import '../../../../routing/app_router.dart';

/// User profile data provider
final userProfileProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value(null);

  final firestore = ref.watch(firestoreServiceProvider);
  return firestore.watchUser(user.uid).map((doc) => doc.data());
});

/// Profile screen
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profileAsync = ref.watch(userProfileProvider);
    final credits = ref.watch(userCreditsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.offWhite,
      body: SafeArea(
        child: profileAsync.when(
          data: (profile) {
            if (profile == null) return const SizedBox();

            return CustomScrollView(
              slivers: [
                // Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.pop(),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkCard
                                  : AppColors.grey100,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: isDark ? AppColors.white : AppColors.grey700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => context.push(Routes.editProfile),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkCard
                                  : AppColors.grey100,
                              borderRadius: BorderRadius.circular(AppRadius.round),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_rounded,
                                  size: 16,
                                  color:
                                      isDark ? AppColors.white : AppColors.grey700,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Edit',
                                  style: AppTypography.labelMedium.copyWith(
                                    color: isDark
                                        ? AppColors.white
                                        : AppColors.grey700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Profile content
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: FadeSlideAnimation(
                      child: Column(
                        children: [
                          // Avatar
                          Avatar(
                            imageUrl: profile['photoUrl'],
                            name: profile['name'],
                            size: 120,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Name & Age
                          Text(
                            '${profile['name']}, ${profile['age']}',
                            style: AppTypography.headlineLarge.copyWith(
                              color: isDark ? AppColors.white : AppColors.grey900,
                            ),
                          ),

                          // Bio
                          if (profile['bio'] != null &&
                              profile['bio'].toString().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              profile['bio'],
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.grey500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],

                          const SizedBox(height: AppSpacing.xxl),

                          // Credits card
                          GlassCard(
                            onTap: () => context.push(Routes.paywall),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppColors.gold.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: const Icon(
                                    Icons.bolt_rounded,
                                    color: AppColors.gold,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '$credits Credits',
                                        style: AppTypography.headlineSmall.copyWith(
                                          color: isDark
                                              ? AppColors.white
                                              : AppColors.grey900,
                                        ),
                                      ),
                                      Text(
                                        'Tap to get more',
                                        style: AppTypography.labelSmall.copyWith(
                                          color: AppColors.grey500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.grey400,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: AppSpacing.xxxl),

                          // Settings section
                          _SettingsSection(isDark: isDark),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(),
          ),
          error: (_, __) => const Center(
            child: Text('Failed to load profile'),
          ),
        ),
      ),
    );
  }
}

/// Settings section
class _SettingsSection extends ConsumerWidget {
  final bool isDark;

  const _SettingsSection({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.sm),
          child: Text(
            'Settings',
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.grey500,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Theme toggle
        _SettingsTile(
          icon: Icons.dark_mode_outlined,
          title: 'Dark mode',
          trailing: Switch.adaptive(
            value: isDark,
            onChanged: (value) {
              final mode = value ? ThemeMode.dark : ThemeMode.light;
              ref.read(themeModeProvider.notifier).state = mode;
              HapticFeedback.selectionClick();
            },
            activeColor: AppColors.accent,
          ),
        ),

        _SettingsTile(
          icon: Icons.notifications_outlined,
          title: 'Notifications',
          onTap: () {
            // TODO: Notification settings
          },
        ),

        _SettingsTile(
          icon: Icons.privacy_tip_outlined,
          title: 'Privacy',
          onTap: () {
            // TODO: Privacy settings
          },
        ),

        _SettingsTile(
          icon: Icons.help_outline_rounded,
          title: 'Help & Support',
          onTap: () {
            // TODO: Help screen
          },
        ),

        const SizedBox(height: AppSpacing.xl),

        // Logout
        Center(
          child: PremiumButton(
            label: 'Sign out',
            variant: ButtonVariant.ghost,
            onPressed: () async {
              HapticFeedback.mediumImpact();
              await ref.read(authServiceProvider).signOut();
              if (context.mounted) {
                context.go(Routes.onboarding);
              }
            },
          ),
        ),

        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

/// Settings tile
class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        margin: const EdgeInsets.only(bottom: 2),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: isDark ? AppColors.grey400 : AppColors.grey600,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.white : AppColors.grey900,
                ),
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.grey400,
              ),
          ],
        ),
      ),
    );
  }
}
