import 'package:flutter/material.dart';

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
    final start = (index * 0.065).clamp(0.0, 0.72);
    final end = (start + 0.48).clamp(0.0, 1.0);

    final animation = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value.clamp(0.0, 1.0);
        final bounce = Curves.easeOutBack.transform(t).clamp(0.0, 1.15);
        return Transform.translate(
          offset: Offset(offsetX * (1 - t), offsetY * (1 - t)),
          child: Transform.scale(
            scale: 0.90 + (0.10 * bounce.clamp(0.0, 1.0)),
            child: Opacity(opacity: t, child: child),
          ),
        );
      },
      child: child,
    );
  }
}
