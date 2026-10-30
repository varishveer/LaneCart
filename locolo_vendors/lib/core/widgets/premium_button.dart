import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

enum PremiumButtonSize { compact, standard }

class PremiumButton extends StatelessWidget {
  const PremiumButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.showArrow = true,
    this.expanded = false,
    this.size = PremiumButtonSize.standard,
    this.isLoading = false,
    this.borderRadius,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool showArrow;
  final bool expanded;
  final PremiumButtonSize size;
  final bool isLoading;
  final double? borderRadius;

  bool get _isCompact => size == PremiumButtonSize.compact;
  bool get _enabled => onPressed != null && !isLoading;
  bool get _showActiveStyle => isLoading || _enabled;

  double get _radius => borderRadius ?? (_isCompact ? 14 : 28);

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = _isCompact ? 16.0 : 20.0;
    final verticalPadding = _isCompact ? 11.0 : 15.0;
    final fontSize = _isCompact ? 14.0 : 15.0;
    final arrowSize = _isCompact ? 16.0 : 18.0;
    final loaderSize = _isCompact ? 18.0 : 22.0;
    // Keep button height stable between label and loader states.
    final contentHeight = fontSize * 1.45;

    final content = isLoading
        ? SizedBox(
            width: expanded ? double.infinity : null,
            height: contentHeight,
            child: Center(
              child: SizedBox(
                width: loaderSize,
                height: loaderSize,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.white,
                ),
              ),
            ),
          )
        : Row(
            mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: arrowSize, color: AppColors.yellow),
                const SizedBox(width: 8),
              ],
              if (expanded)
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      size: fontSize,
                      color: AppColors.white,
                      weight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Text(
                  label,
                  style: AppTheme.body(
                    size: fontSize,
                    color: AppColors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              if (showArrow && icon == null) ...[
                SizedBox(width: _isCompact ? 6 : 8),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: arrowSize,
                  color: AppColors.yellow,
                ),
              ],
            ],
          );

    final child = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _showActiveStyle
              ? const [AppColors.primaryPurple, AppColors.neonPurple]
              : [
                  AppColors.primaryPurple.withValues(alpha: 0.45),
                  AppColors.neonPurple.withValues(alpha: 0.45),
                ],
        ),
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: _showActiveStyle
            ? [
                BoxShadow(
                  color: AppColors.primaryPurple.withValues(alpha: 0.28),
                  blurRadius: _isCompact ? 14 : 16,
                  offset: Offset(0, _isCompact ? 6 : 8),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(_radius),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: verticalPadding,
            ),
            child: content,
          ),
        ),
      ),
    );

    if (expanded) {
      return SizedBox(width: double.infinity, child: child);
    }
    return child;
  }
}
