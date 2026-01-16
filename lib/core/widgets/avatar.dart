import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../theme/app_theme.dart';
import 'skeleton_loader.dart';

/// Premium avatar widget with online indicator and loading states
class Avatar extends StatelessWidget {
  final String? imageUrl;
  final String? name;
  final double size;
  final bool isOnline;
  final bool showOnlineIndicator;
  final VoidCallback? onTap;
  final double borderWidth;
  final Color? borderColor;

  const Avatar({
    super.key,
    this.imageUrl,
    this.name,
    this.size = 48,
    this.isOnline = false,
    this.showOnlineIndicator = false,
    this.onTap,
    this.borderWidth = 0,
    this.borderColor,
  });

  String _getInitials() {
    if (name == null || name!.isEmpty) return '?';
    final parts = name!.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name![0].toUpperCase();
  }

  Color _getAvatarColor() {
    if (name == null || name!.isEmpty) return AppColors.grey400;
    final hash = name.hashCode;
    final colors = [
      AppColors.accent,
      AppColors.success,
      AppColors.warning,
      const Color(0xFFEC4899),
      const Color(0xFF8B5CF6),
      const Color(0xFF06B6D4),
    ];
    return colors[hash.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget avatar;

    if (imageUrl != null && imageUrl!.isNotEmpty) {
      avatar = CachedNetworkImage(
        imageUrl: imageUrl!,
        imageBuilder: (context, imageProvider) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            image: DecorationImage(
              image: imageProvider,
              fit: BoxFit.cover,
            ),
            border: borderWidth > 0
                ? Border.all(
                    color: borderColor ??
                        (isDark ? AppColors.darkBorder : AppColors.white),
                    width: borderWidth,
                  )
                : null,
            boxShadow: AppShadows.soft,
          ),
        ),
        placeholder: (context, url) => SkeletonLoader.avatar(size: size),
        errorWidget: (context, url, error) => _buildPlaceholder(isDark),
      );
    } else {
      avatar = _buildPlaceholder(isDark);
    }

    if (showOnlineIndicator) {
      avatar = Stack(
        children: [
          avatar,
          Positioned(
            right: 0,
            bottom: 0,
            child: AnimatedContainer(
              duration: AppDurations.fast,
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: isOnline ? AppColors.success : AppColors.grey400,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark ? AppColors.darkSurface : AppColors.white,
                  width: size * 0.06,
                ),
                boxShadow: isOnline
                    ? [
                        BoxShadow(
                          color: AppColors.success.withOpacity(0.4),
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ],
      );
    }

    if (onTap != null) {
      avatar = GestureDetector(
        onTap: onTap,
        child: avatar,
      );
    }

    return avatar;
  }

  Widget _buildPlaceholder(bool isDark) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _getAvatarColor(),
        shape: BoxShape.circle,
        border: borderWidth > 0
            ? Border.all(
                color: borderColor ??
                    (isDark ? AppColors.darkBorder : AppColors.white),
                width: borderWidth,
              )
            : null,
        boxShadow: AppShadows.soft,
      ),
      child: Center(
        child: Text(
          _getInitials(),
          style: TextStyle(
            color: AppColors.white,
            fontSize: size * 0.38,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }
}

/// Group of overlapping avatars
class AvatarGroup extends StatelessWidget {
  final List<String?> imageUrls;
  final List<String?> names;
  final double size;
  final double overlap;
  final int maxVisible;
  final int? extraCount;

  const AvatarGroup({
    super.key,
    required this.imageUrls,
    this.names = const [],
    this.size = 32,
    this.overlap = 0.3,
    this.maxVisible = 3,
    this.extraCount,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visibleCount = imageUrls.length > maxVisible
        ? maxVisible
        : imageUrls.length;
    final extra = extraCount ?? (imageUrls.length > maxVisible
        ? imageUrls.length - maxVisible
        : 0);

    return SizedBox(
      width: size + (visibleCount - 1) * size * (1 - overlap) +
          (extra > 0 ? size * (1 - overlap) : 0),
      height: size,
      child: Stack(
        children: [
          for (int i = 0; i < visibleCount; i++)
            Positioned(
              left: i * size * (1 - overlap),
              child: Avatar(
                imageUrl: imageUrls[i],
                name: i < names.length ? names[i] : null,
                size: size,
                borderWidth: 2,
                borderColor: isDark ? AppColors.darkSurface : AppColors.white,
              ),
            ),
          if (extra > 0)
            Positioned(
              left: visibleCount * size * (1 - overlap),
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.grey200,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? AppColors.darkSurface : AppColors.white,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    '+$extra',
                    style: TextStyle(
                      color: isDark ? AppColors.grey400 : AppColors.grey600,
                      fontSize: size * 0.32,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
