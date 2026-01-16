import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/input_field.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/animations/fade_slide_animation.dart';
import '../../../../services/firebase/auth_service.dart';
import '../../../../services/firebase/firestore_service.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../routing/app_router.dart';

/// Profile setup screen after authentication
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  File? _selectedImage;
  int _selectedAge = 21;
  bool _isLoading = false;
  String? _error;
  int _currentStep = 0;

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    HapticFeedback.selectionClick();

    final picker = ImagePicker();
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() => _selectedImage = File(image.path));
    }
  }

  Future<void> _completeSetup() async {
    if (_isLoading) return;
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your name');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    HapticFeedback.mediumImpact();

    try {
      final user = ref.read(currentUserProvider);
      if (user == null) throw Exception('Not authenticated');

      final firestore = ref.read(firestoreServiceProvider);
      final storage = ref.read(storageServiceProvider);

      String? photoUrl;
      if (_selectedImage != null) {
        photoUrl = await storage.uploadProfilePhoto(user.uid, _selectedImage!);
      }

      await firestore.createUser(user.uid, {
        'name': _nameController.text.trim(),
        'age': _selectedAge,
        'bio': _bioController.text.trim(),
        'photoUrl': photoUrl,
        'email': user.email,
        'profileComplete': true,
      });

      if (mounted) {
        context.go(Routes.home);
      }
    } catch (e) {
      setState(() => _error = 'Failed to save profile. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _nextStep() {
    if (_currentStep == 0 && _selectedImage == null) {
      setState(() => _error = 'Please add a photo');
      return;
    }
    if (_currentStep == 1 && _nameController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your name');
      return;
    }

    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      _currentStep++;
    });
  }

  void _prevStep() {
    if (_currentStep > 0) {
      HapticFeedback.selectionClick();
      setState(() {
        _error = null;
        _currentStep--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
                  if (_currentStep > 0)
                    GestureDetector(
                      onTap: _prevStep,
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
                    )
                  else
                    const SizedBox(width: 44),
                  Expanded(
                    child: _StepIndicator(
                      currentStep: _currentStep,
                      totalSteps: 3,
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),

            // Content
            Expanded(
              child: AnimatedSwitcher(
                duration: AppDurations.normal,
                child: _buildStep(),
              ),
            ),

            // Error & CTA
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                children: [
                  if (_error != null) ...[
                    Text(
                      _error!,
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  PremiumButton(
                    label: _currentStep == 2 ? 'Complete' : 'Continue',
                    onPressed: _currentStep == 2 ? _completeSetup : _nextStep,
                    isLoading: _isLoading,
                    width: double.infinity,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_currentStep) {
      case 0:
        return _PhotoStep(
          key: const ValueKey('photo'),
          selectedImage: _selectedImage,
          onPickImage: _pickImage,
        );
      case 1:
        return _NameAgeStep(
          key: const ValueKey('name'),
          nameController: _nameController,
          selectedAge: _selectedAge,
          onAgeChanged: (age) => setState(() => _selectedAge = age),
        );
      case 2:
        return _BioStep(
          key: const ValueKey('bio'),
          bioController: _bioController,
        );
      default:
        return const SizedBox();
    }
  }
}

/// Step indicator
class _StepIndicator extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const _StepIndicator({
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        final isActive = index <= currentStep;
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 4,
            decoration: BoxDecoration(
              color: isActive ? AppColors.accent : AppColors.grey300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }
}

/// Photo step
class _PhotoStep extends StatelessWidget {
  final File? selectedImage;
  final VoidCallback onPickImage;

  const _PhotoStep({
    super.key,
    this.selectedImage,
    required this.onPickImage,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ScaleFadeAnimation(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Add a photo',
              style: AppTypography.displaySmall.copyWith(
                color: isDark ? AppColors.white : AppColors.grey900,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Show others who you are',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.grey500,
              ),
            ),
            const SizedBox(height: AppSpacing.xxxl),
            GestureDetector(
              onTap: onPickImage,
              child: selectedImage != null
                  ? Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(80),
                        image: DecorationImage(
                          image: FileImage(selectedImage!),
                          fit: BoxFit.cover,
                        ),
                        boxShadow: AppShadows.medium,
                      ),
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBg
                                  : AppColors.offWhite,
                              width: 3,
                            ),
                          ),
                          child: const Icon(
                            Icons.edit_rounded,
                            size: 20,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    )
                  : Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : AppColors.grey100,
                        borderRadius: BorderRadius.circular(80),
                        border: Border.all(
                          color:
                              isDark ? AppColors.darkBorder : AppColors.grey200,
                          width: 2,
                          strokeAlign: BorderSide.strokeAlignOutside,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_rounded,
                            size: 40,
                            color: AppColors.grey500,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Tap to add',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.grey500,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Name and age step
class _NameAgeStep extends StatelessWidget {
  final TextEditingController nameController;
  final int selectedAge;
  final ValueChanged<int> onAgeChanged;

  const _NameAgeStep({
    super.key,
    required this.nameController,
    required this.selectedAge,
    required this.onAgeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ScaleFadeAnimation(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'About you',
              style: AppTypography.displaySmall.copyWith(
                color: isDark ? AppColors.white : AppColors.grey900,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Let others know who you are',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.grey500,
              ),
            ),
            const SizedBox(height: AppSpacing.xxxl),
            InputField(
              label: 'Name',
              hint: 'Your first name',
              controller: nameController,
              textInputAction: TextInputAction.next,
              maxLength: 30,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Age',
              style: AppTypography.labelMedium.copyWith(
                color: isDark ? AppColors.grey400 : AppColors.grey600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _AgeSelector(
              selectedAge: selectedAge,
              onAgeChanged: onAgeChanged,
            ),
          ],
        ),
      ),
    );
  }
}

/// Age selector wheel
class _AgeSelector extends StatefulWidget {
  final int selectedAge;
  final ValueChanged<int> onAgeChanged;

  const _AgeSelector({
    required this.selectedAge,
    required this.onAgeChanged,
  });

  @override
  State<_AgeSelector> createState() => _AgeSelectorState();
}

class _AgeSelectorState extends State<_AgeSelector> {
  late FixedExtentScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = FixedExtentScrollController(
      initialItem: widget.selectedAge - 18,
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

    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.grey50,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: ListWheelScrollView.useDelegate(
        controller: _controller,
        itemExtent: 50,
        perspective: 0.005,
        diameterRatio: 1.5,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: (index) {
          HapticFeedback.selectionClick();
          widget.onAgeChanged(index + 18);
        },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: 82, // 18 to 99
          builder: (context, index) {
            final age = index + 18;
            final isSelected = age == widget.selectedAge;

            return Center(
              child: AnimatedDefaultTextStyle(
                duration: AppDurations.fast,
                style: AppTypography.headlineLarge.copyWith(
                  color: isSelected
                      ? (isDark ? AppColors.white : AppColors.grey900)
                      : AppColors.grey400,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                ),
                child: Text('$age'),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Bio step
class _BioStep extends StatelessWidget {
  final TextEditingController bioController;

  const _BioStep({
    super.key,
    required this.bioController,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ScaleFadeAnimation(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'Add a bio',
              style: AppTypography.displaySmall.copyWith(
                color: isDark ? AppColors.white : AppColors.grey900,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Optional but recommended',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.grey500,
              ),
            ),
            const SizedBox(height: AppSpacing.xxxl),
            InputField(
              label: 'Bio',
              hint: 'Tell people something interesting...',
              controller: bioController,
              maxLines: 4,
              maxLength: 150,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Keep it short and authentic',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.grey500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
