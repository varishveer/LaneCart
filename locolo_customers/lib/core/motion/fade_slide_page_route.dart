import 'package:flutter/material.dart';

/// Shared fade + slight slide route used across the customer app.
class FadeSlidePageRoute<T> extends PageRouteBuilder<T> {
  FadeSlidePageRoute({
    required Widget page,
    Duration duration = const Duration(milliseconds: 340),
    double offsetY = 18,
  }) : super(
          transitionDuration: duration,
          reverseTransitionDuration: Duration(
            milliseconds: (duration.inMilliseconds * 0.78).round(),
          ),
          pageBuilder: (_, _, _) => page,
          transitionsBuilder: (_, animation, _, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(0, offsetY / 120),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}
