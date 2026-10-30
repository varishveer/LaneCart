import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Shared modern surfaces for Lane Cart cards.
abstract final class AppSurfaces {
  static const radiusLg = 24.0;
  static const radiusMd = 18.0;
  static const radiusSm = 14.0;

  /// Card-sized soft lift (large panels only — not for circles / pills).
  static List<BoxShadow> get softLift => [
        BoxShadow(
          color: const Color(0xFF052659).withValues(alpha: 0.08),
          blurRadius: 28,
          offset: const Offset(0, 14),
          spreadRadius: -6,
        ),
        BoxShadow(
          color: const Color(0xFF0A2540).withValues(alpha: 0.04),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get softLiftStrong => [
        BoxShadow(
          color: AppColors.primaryPurple.withValues(alpha: 0.16),
          blurRadius: 32,
          offset: const Offset(0, 16),
          spreadRadius: -4,
        ),
        BoxShadow(
          color: AppColors.neonPurple.withValues(alpha: 0.08),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  /// Tight shadow for circular / pill controls.
  ///
  /// Never pair [BoxShape.circle] with [BoxShadow] — Flutter paints a square
  /// shadow. Use [BorderRadius.circular] (999+) or [CircleIconShell] instead.
  static List<BoxShadow> get softLiftRound => [
        BoxShadow(
          color: const Color(0xFF052659).withValues(alpha: 0.12),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ];

  static List<BoxShadow> softLiftRoundTinted(Color color) => [
        BoxShadow(
          color: color.withValues(alpha: 0.28),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static BoxDecoration card({
    BorderRadius? borderRadius,
    Color? color,
    bool elevated = true,
    bool highlight = false,
  }) {
    final radius = borderRadius ?? BorderRadius.circular(radiusLg);
    return BoxDecoration(
      color: color ?? AppColors.white,
      borderRadius: radius,
      border: Border.all(
        color: highlight
            ? AppColors.neonPurple.withValues(alpha: 0.4)
            : const Color(0xFFE8EEF5),
        width: highlight ? 1.2 : 1,
      ),
      boxShadow: elevated ? softLift : null,
    );
  }

  static BoxDecoration productCard() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(radiusLg),
      border: Border.all(color: const Color(0xFFE8EEF5)),
      boxShadow: softLift,
    );
  }

  /// Circular frosted disc. Uses stadium [borderRadius] so the shadow is round
  /// (not [BoxShape.circle], which paints a square shadow in Flutter).
  static BoxDecoration frostedCircle({double alpha = 0.92}) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      color: AppColors.white.withValues(alpha: alpha),
      border: Border.all(
        color: AppColors.white.withValues(alpha: 0.85),
      ),
      boxShadow: softLiftRound,
    );
  }

  /// Fully round decoration with a matching round shadow.
  static BoxDecoration circle({
    Color? color,
    Border? border,
    List<BoxShadow>? boxShadow,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      color: color ?? AppColors.white,
      border: border,
      boxShadow: boxShadow ?? softLiftRound,
    );
  }
}

/// Circular tappable control with a true circular Material shadow.
class CircleIconShell extends StatelessWidget {
  const CircleIconShell({
    super.key,
    required this.size,
    required this.child,
    this.onTap,
    this.color,
    this.elevation = 2.5,
    this.shadowColor,
  });

  final double size;
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final double elevation;
  final Color? shadowColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? AppColors.white,
      shape: const CircleBorder(),
      elevation: elevation,
      shadowColor:
          shadowColor ?? AppColors.primaryPurple.withValues(alpha: 0.32),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: child,
        ),
      ),
    );
  }
}

/// Soft elevated card shell used across product / list surfaces.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.borderRadius,
    this.clip = true,
    this.highlight = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final bool clip;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(AppSurfaces.radiusLg);
    final content = Container(
      padding: padding,
      decoration: AppSurfaces.card(
        borderRadius: radius,
        highlight: highlight,
      ),
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: content,
      ),
    );
  }
}
