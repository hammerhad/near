import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/premium_button.dart';

/// Signal detail screen (placeholder - mainly handled by signals_screen)
class SignalDetailScreen extends ConsumerWidget {
  final String signalId;

  const SignalDetailScreen({super.key, required this.signalId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.offWhite,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Signal: $signalId',
                style: AppTypography.bodyMedium.copyWith(
                  color: isDark ? AppColors.white : AppColors.grey900,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumButton(
                label: 'Go back',
                onPressed: () => context.pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
