import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Premium animated bottom sheet
class AnimatedSheet extends StatefulWidget {
  final Widget child;
  final double? initialHeight;
  final double? maxHeight;
  final bool enableDrag;
  final VoidCallback? onClose;
  final Color? backgroundColor;

  const AnimatedSheet({
    super.key,
    required this.child,
    this.initialHeight,
    this.maxHeight,
    this.enableDrag = true,
    this.onClose,
    this.backgroundColor,
  });

  /// Show the sheet as a modal
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    double? initialHeight,
    double? maxHeight,
    bool enableDrag = true,
    bool isDismissible = true,
    Color? backgroundColor,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      builder: (context) => AnimatedSheet(
        initialHeight: initialHeight,
        maxHeight: maxHeight,
        enableDrag: enableDrag,
        backgroundColor: backgroundColor,
        child: child,
      ),
    );
  }

  @override
  State<AnimatedSheet> createState() => _AnimatedSheetState();
}

class _AnimatedSheetState extends State<AnimatedSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppDurations.normal,
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: AppCurves.smooth,
    ));

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = widget.backgroundColor ??
        (isDark ? AppColors.darkSurface : AppColors.white);
    final screenHeight = MediaQuery.of(context).size.height;
    final maxH = widget.maxHeight ?? screenHeight * 0.9;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: maxH,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xxl),
                ),
                boxShadow: AppShadows.large,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  if (widget.enableDrag)
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 8),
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
                  Flexible(child: widget.child),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Slide-up panel with snap points
class SnapSheet extends StatefulWidget {
  final Widget child;
  final Widget? header;
  final List<double> snapPoints;
  final double initialSnap;
  final Color? backgroundColor;
  final bool enableDrag;

  const SnapSheet({
    super.key,
    required this.child,
    this.header,
    this.snapPoints = const [0.3, 0.6, 0.9],
    this.initialSnap = 0.3,
    this.backgroundColor,
    this.enableDrag = true,
  });

  @override
  State<SnapSheet> createState() => _SnapSheetState();
}

class _SnapSheetState extends State<SnapSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late double _currentHeight;
  double _dragStartHeight = 0;

  @override
  void initState() {
    super.initState();
    _currentHeight = widget.initialSnap;
    _controller = AnimationController(
      duration: AppDurations.normal,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    _dragStartHeight = _currentHeight;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final screenHeight = MediaQuery.of(context).size.height;
    setState(() {
      _currentHeight -= details.primaryDelta! / screenHeight;
      _currentHeight = _currentHeight.clamp(
        widget.snapPoints.first,
        widget.snapPoints.last,
      );
    });
  }

  void _onDragEnd(DragEndDetails details) {
    // Find nearest snap point
    double nearestSnap = widget.snapPoints.first;
    double minDistance = double.infinity;

    for (final snap in widget.snapPoints) {
      final distance = (_currentHeight - snap).abs();
      if (distance < minDistance) {
        minDistance = distance;
        nearestSnap = snap;
      }
    }

    // Animate to snap point
    final start = _currentHeight;
    _controller.reset();

    final animation = Tween<double>(begin: start, end: nearestSnap).animate(
      CurvedAnimation(parent: _controller, curve: AppCurves.spring),
    );

    animation.addListener(() {
      setState(() {
        _currentHeight = animation.value;
      });
    });

    _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = widget.backgroundColor ??
        (isDark ? AppColors.darkSurface : AppColors.white);
    final screenHeight = MediaQuery.of(context).size.height;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: screenHeight * _currentHeight,
      child: GestureDetector(
        onVerticalDragStart: widget.enableDrag ? _onDragStart : null,
        onVerticalDragUpdate: widget.enableDrag ? _onDragUpdate : null,
        onVerticalDragEnd: widget.enableDrag ? _onDragEnd : null,
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadius.xxl),
            ),
            boxShadow: AppShadows.large,
          ),
          child: Column(
            children: [
              // Drag handle
              if (widget.enableDrag)
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 8),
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
              if (widget.header != null) widget.header!,
              // Content
              Expanded(child: widget.child),
            ],
          ),
        ),
      ),
    );
  }
}
