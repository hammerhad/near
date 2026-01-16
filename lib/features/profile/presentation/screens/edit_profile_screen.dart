import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/premium_button.dart';
import '../../../../core/widgets/input_field.dart';
import '../../../../services/firebase/auth_service.dart';
import '../../../../services/firebase/firestore_service.dart';
import '../../../../services/firebase/storage_service.dart';
import 'profile_screen.dart';

/// Edit profile screen
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();

  File? _selectedImage;
  String? _currentPhotoUrl;
  bool _isLoading = false;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    final profile = ref.read(userProfileProvider).value;
    if (profile != null) {
      _nameController.text = profile['name'] ?? '';
      _bioController.text = profile['bio'] ?? '';
      _currentPhotoUrl = profile['photoUrl'];
    }
  }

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
      setState(() {
        _selectedImage = File(image.path);
        _hasChanges = true;
      });
    }
  }

  Future<void> _saveChanges() async {
    if (_isLoading) return;
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty')),
      );
      return;
    }

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    try {
      final user = ref.read(currentUserProvider);
      if (user == null) throw Exception('Not authenticated');

      final firestore = ref.read(firestoreServiceProvider);
      final storage = ref.read(storageServiceProvider);

      String? photoUrl = _currentPhotoUrl;
      if (_selectedImage != null) {
        photoUrl = await storage.uploadProfilePhoto(user.uid, _selectedImage!);
      }

      await firestore.updateUser(user.uid, {
        'name': _nameController.text.trim(),
        'bio': _bioController.text.trim(),
        'photoUrl': photoUrl,
      });

      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save changes')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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
                        Icons.close_rounded,
                        color: isDark ? AppColors.white : AppColors.grey700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Edit Profile',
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.lg),

                    // Photo
                    GestureDetector(
                      onTap: _pickImage,
                      child: Stack(
                        children: [
                          if (_selectedImage != null)
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                image: DecorationImage(
                                  image: FileImage(_selectedImage!),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            )
                          else
                            Avatar(
                              imageUrl: _currentPhotoUrl,
                              name: _nameController.text,
                              size: 120,
                            ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 36,
                              height: 36,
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
                                Icons.camera_alt_rounded,
                                size: 18,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.xxxl),

                    // Name
                    InputField(
                      label: 'Name',
                      hint: 'Your first name',
                      controller: _nameController,
                      maxLength: 30,
                      onChanged: (_) => setState(() => _hasChanges = true),
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // Bio
                    InputField(
                      label: 'Bio',
                      hint: 'Tell people something interesting...',
                      controller: _bioController,
                      maxLines: 4,
                      maxLength: 150,
                      onChanged: (_) => setState(() => _hasChanges = true),
                    ),
                  ],
                ),
              ),
            ),

            // Save button
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: PremiumButton(
                label: 'Save changes',
                onPressed: _hasChanges ? _saveChanges : null,
                isLoading: _isLoading,
                isEnabled: _hasChanges,
                width: double.infinity,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
