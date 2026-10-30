import 'package:flutter/material.dart';

/// Soft Lane Cart screen atmosphere with a slow drifting wash.
class AppPageBackground extends StatefulWidget {
  const AppPageBackground({
    super.key,
    required this.child,
    this.animate = true,
  });

  final Widget child;
  final bool animate;

  @override
  State<AppPageBackground> createState() => _AppPageBackgroundState();
}

class _AppPageBackgroundState extends State<AppPageBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = widget.animate ? _controller.value : 0.35;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-0.2 + t * 0.4, -1),
              end: Alignment(0.3 - t * 0.2, 1),
              colors: [
                Color.lerp(
                  const Color(0xFFEAF4FF),
                  const Color(0xFFDCEEFF),
                  t,
                )!,
                const Color(0xFFF4F8FC),
                Color.lerp(
                  const Color(0xFFF7FBFF),
                  const Color(0xFFEEF6FC),
                  1 - t,
                )!,
              ],
              stops: const [0.0, 0.42, 1.0],
            ),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
