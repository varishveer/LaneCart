import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class PremiumBackButton extends StatefulWidget {
  const PremiumBackButton({
    super.key,
    this.onPressed,
    this.color = AppColors.primaryPurple,
    this.backgroundColor = AppColors.white,
  });

  final VoidCallback? onPressed;
  final Color color;
  final Color backgroundColor;

  @override
  State<PremiumBackButton> createState() => _PremiumBackButtonState();
}

class _PremiumBackButtonState extends State<PremiumBackButton> {
  double _scale = 1;

  Future<void> _handleTap() async {
    setState(() => _scale = 0.9);
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (!mounted) return;
    setState(() => _scale = 1);
    final onPressed = widget.onPressed;
    if (onPressed != null) {
      onPressed();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _scale,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: widget.backgroundColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: widget.color.withValues(alpha: 0.1),
          ),
        ),
        child: InkWell(
          onTap: _handleTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              Icons.arrow_back_rounded,
              color: widget.color,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
