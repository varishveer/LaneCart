import 'package:flutter/material.dart';

/// Staggered fade/slide entrance for screen sections.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
    this.offsetY = 22,
    this.offsetX = 0,
  });

  final AnimationController controller;
  final int index;
  final Widget child;
  final double offsetY;
  final double offsetX;

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.06).clamp(0.0, 0.72);
    final end = (start + 0.38).clamp(0.0, 1.0);

    final animation = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        final slide = 1 - Curves.easeOutCubic.transform(t);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(offsetX * slide, offsetY * slide),
            child: Transform.scale(
              scale: 0.96 + (0.04 * t),
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
