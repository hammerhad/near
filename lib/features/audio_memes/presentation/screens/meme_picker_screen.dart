import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/meme_pill.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/animations/fade_slide_animation.dart';
import '../../../../services/audio_memes/audio_memes_service.dart';

/// Meme picker screen
class MemePickerScreen extends ConsumerStatefulWidget {
  const MemePickerScreen({super.key});

  @override
  ConsumerState<MemePickerScreen> createState() => _MemePickerScreenState();
}

class _MemePickerScreenState extends ConsumerState<MemePickerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  String _selectedCategory = 'All';
  String? _selectedMemeId;
  String? _playingMemeId;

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
    // Stop audio when leaving
    ref.read(audioMemesServiceProvider).stop();
    super.dispose();
  }

  void _selectMeme(AudioMeme meme) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMemeId = meme.id;
    });
  }

  void _playMeme(AudioMeme meme) {
    HapticFeedback.lightImpact();
    final service = ref.read(audioMemesServiceProvider);

    if (_playingMemeId == meme.id) {
      service.stop();
      setState(() => _playingMemeId = null);
    } else {
      service.playMeme(meme);
      setState(() => _playingMemeId = meme.id);

      // Auto-stop after duration
      Future.delayed(meme.duration + const Duration(milliseconds: 100), () {
        if (mounted && _playingMemeId == meme.id) {
          setState(() => _playingMemeId = null);
        }
      });
    }
  }

  void _confirmSelection() {
    if (_selectedMemeId != null) {
      HapticFeedback.mediumImpact();
      context.pop(_selectedMemeId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final memesAsync = ref.watch(audioMemesProvider);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Container(
              margin: const EdgeInsets.only(top: 80),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xxl),
                ),
                boxShadow: AppShadows.large,
              ),
              child: Column(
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

                  // Header
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.pop(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color:
                                  isDark ? AppColors.darkCard : AppColors.grey100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: isDark ? AppColors.white : AppColors.grey700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Voice Memes',
                          style: AppTypography.headlineSmall.copyWith(
                            color: isDark ? AppColors.white : AppColors.grey900,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),

                  // Category filter
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      children: [
                        _CategoryChip(
                          label: 'All',
                          isSelected: _selectedCategory == 'All',
                          onTap: () =>
                              setState(() => _selectedCategory = 'All'),
                        ),
                        ...MemeCategories.all.map((category) {
                          return _CategoryChip(
                            label: category,
                            isSelected: _selectedCategory == category,
                            onTap: () =>
                                setState(() => _selectedCategory = category),
                          );
                        }),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Memes list
                  Expanded(
                    child: memesAsync.when(
                      data: (memes) {
                        final filteredMemes = _selectedCategory == 'All'
                            ? memes
                            : memes
                                .where((m) => m.category == _selectedCategory)
                                .toList();

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          itemCount: filteredMemes.length,
                          itemBuilder: (context, index) {
                            final meme = filteredMemes[index];
                            return FadeSlideAnimation(
                              index: index,
                              child: Padding(
                                padding:
                                    const EdgeInsets.only(bottom: AppSpacing.md),
                                child: MemeCard(
                                  title: meme.title,
                                  category: meme.category,
                                  duration: meme.duration,
                                  isPlaying: _playingMemeId == meme.id,
                                  isSelected: _selectedMemeId == meme.id,
                                  onTap: () => _selectMeme(meme),
                                  onPlay: () => _playMeme(meme),
                                ),
                              ),
                            );
                          },
                        );
                      },
                      loading: () => ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        itemCount: 5,
                        itemBuilder: (context, index) => const Padding(
                          padding: EdgeInsets.only(bottom: AppSpacing.md),
                          child: SkeletonLoader(height: 72),
                        ),
                      ),
                      error: (_, __) => const Center(
                        child: Text('Failed to load memes'),
                      ),
                    ),
                  ),

                  // Confirm button
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: SafeArea(
                      top: false,
                      child: PremiumButton(
                        label: _selectedMemeId != null
                            ? 'Attach meme'
                            : 'Select a meme',
                        onPressed:
                            _selectedMemeId != null ? _confirmSelection : null,
                        isEnabled: _selectedMemeId != null,
                        width: double.infinity,
                      ),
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

/// Category filter chip
class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        margin: const EdgeInsets.only(right: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.accent
              : (isDark ? AppColors.darkCard : AppColors.grey100),
          borderRadius: BorderRadius.circular(AppRadius.round),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: isSelected
                ? AppColors.white
                : (isDark ? AppColors.grey400 : AppColors.grey600),
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
