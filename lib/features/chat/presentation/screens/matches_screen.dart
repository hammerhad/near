import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/animations/fade_slide_animation.dart';
import '../../../../services/firebase/auth_service.dart';
import '../../domain/chat_service.dart';
import '../../../../routing/app_router.dart';

/// Matches screen
class MatchesScreen extends ConsumerWidget {
  const MatchesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final matchesAsync = ref.watch(matchesProvider);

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
                    'Matches',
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
              child: matchesAsync.when(
                data: (matches) {
                  if (matches.isEmpty) {
                    return EmptyState.noMatches();
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    itemCount: matches.length,
                    itemBuilder: (context, index) {
                      final match = matches[index];
                      return FadeSlideAnimation(
                        index: index,
                        child: _MatchTile(match: match),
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
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      itemCount: 5,
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(bottom: AppSpacing.md),
        child: ChatMessageSkeleton(),
      ),
    );
  }
}

/// Match tile
class _MatchTile extends ConsumerWidget {
  final Match match;

  const _MatchTile({required this.match});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(currentUserProvider);
    final profile = match.otherUserProfile;
    final isUnread = match.lastSenderId != null &&
        match.lastSenderId != currentUser?.uid;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/chat/${match.id}');
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            // Avatar
            Avatar(
              imageUrl: profile?['photoUrl'],
              name: profile?['name'],
              size: 56,
            ),
            const SizedBox(width: AppSpacing.md),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          profile?['name'] ?? 'Match',
                          style: AppTypography.labelLarge.copyWith(
                            color: isDark ? AppColors.white : AppColors.grey900,
                            fontWeight:
                                isUnread ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ),
                      if (match.lastMessageAt != null)
                        Text(
                          _formatTime(match.lastMessageAt!),
                          style: AppTypography.labelSmall.copyWith(
                            color: isUnread
                                ? AppColors.accent
                                : AppColors.grey500,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          match.lastMessage ?? 'Start the conversation',
                          style: AppTypography.bodySmall.copyWith(
                            color: isUnread
                                ? (isDark ? AppColors.white : AppColors.grey900)
                                : AppColors.grey500,
                            fontWeight:
                                isUnread ? FontWeight.w500 : FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isUnread)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 8),
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${time.month}/${time.day}';
  }
}
