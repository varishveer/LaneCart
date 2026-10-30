import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'pressable_scale.dart';

enum PremiumButtonSize { compact, standard }

class PremiumButton extends StatelessWidget {
  const PremiumButton({
    super.key,
    required this.label,
    this.onPressed,
    this.showArrow = true,
    this.expanded = false,
    this.size = PremiumButtonSize.standard,
    this.outlined = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool showArrow;
  final bool expanded;
  final PremiumButtonSize size;
  final bool outlined;

  bool get _isCompact => size == PremiumButtonSize.compact;
  bool get _enabled => onPressed != null;

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = _isCompact ? 16.0 : 20.0;
    final verticalPadding = _isCompact ? 12.0 : 15.0;
    final fontSize = _isCompact ? 13.0 : 15.0;
    final radius = _isCompact ? 16.0 : 22.0;

    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (expanded)
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.body(
                size: fontSize,
                color: outlined ? AppColors.primaryPurple : AppColors.white,
                weight: FontWeight.w700,
              ),
            ),
          )
        else
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.body(
                size: fontSize,
                color: outlined ? AppColors.primaryPurple : AppColors.white,
                weight: FontWeight.w700,
              ),
            ),
          ),
        if (showArrow && !outlined) ...[
          SizedBox(width: _isCompact ? 6 : 8),
          Icon(
            Icons.arrow_forward_rounded,
            size: _isCompact ? 16 : 18,
            color: AppColors.yellow,
          ),
        ],
      ],
    );

    final button = Opacity(
      opacity: _enabled ? 1 : 0.55,
      child: Container(
        decoration: BoxDecoration(
          gradient: outlined
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryPurple,
                    Color(0xFF0A4A8A),
                    AppColors.neonPurple,
                  ],
                  stops: [0, 0.55, 1],
                ),
          color: outlined ? AppColors.white : null,
          borderRadius: BorderRadius.circular(radius),
          border: outlined
              ? Border.all(
                  color: AppColors.primaryPurple.withValues(alpha: 0.28),
                  width: 1.4,
                )
              : null,
          boxShadow: outlined
              ? null
              : [
                  BoxShadow(
                    color: AppColors.neonPurple.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: verticalPadding,
          ),
          child: expanded
              ? SizedBox(width: double.infinity, child: child)
              : child,
        ),
      ),
    );

    return PressableScale(
      enabled: _enabled,
      onTap: onPressed,
      scale: 0.96,
      child: button,
    );
  }
}
