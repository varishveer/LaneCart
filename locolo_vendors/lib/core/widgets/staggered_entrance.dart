import 'package:flutter/material.dart';

class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
    this.offsetY = 26,
    this.offsetX = 0,
  });

  final AnimationController controller;
  final int index;
  final Widget child;
  final double offsetY;
  final double offsetX;

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.07).clamp(0.0, 0.7);
    final end = (start + 0.42).clamp(0.0, 1.0);

    final animation = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        final slide = 1 - t;
        return Transform.translate(
          offset: Offset(offsetX * slide, offsetY * slide),
          child: Transform.scale(
            scale: 0.94 + (0.06 * t),
            // Avoid leaving a washed/grey look if opacity settles oddly.
            child: t >= 0.999
                ? child
                : Opacity(opacity: t.clamp(0.0, 1.0), child: child),
          ),
        );
      },
      child: child,
    );
  }
}

class SmoothPageRoute<T> extends PageRouteBuilder<T> {
  SmoothPageRoute({required Widget page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: const Duration(milliseconds: 520),
          reverseTransitionDuration: const Duration(milliseconds: 400),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final enter = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            final exit = CurvedAnimation(
              parent: secondaryAnimation,
              curve: Curves.easeInOutCubic,
            );

            return FadeTransition(
              opacity: Tween<double>(begin: 0, end: 1).animate(enter),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.04, 0.08),
                  end: Offset.zero,
                ).animate(enter),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1).animate(enter),
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset.zero,
                      end: const Offset(-0.04, 0),
                    ).animate(exit),
                    child: child,
                  ),
                ),
              ),
            );
          },
        );
}

Future<T?> showPremiumDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (context, animation, secondaryAnimation) {
      return builder(context);
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.86, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

Future<T?> showPremiumSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (context) {
      return _PremiumSheetEntrance(child: builder(context));
    },
  );
}

class _PremiumSheetEntrance extends StatefulWidget {
  const _PremiumSheetEntrance({required this.child});

  final Widget child;

  @override
  State<_PremiumSheetEntrance> createState() => _PremiumSheetEntranceState();
}

class _PremiumSheetEntranceState extends State<_PremiumSheetEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
