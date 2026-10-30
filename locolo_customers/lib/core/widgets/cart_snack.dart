import 'package:flutter/material.dart';

import '../l10n/l10n_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'cart_icon_button.dart';

/// Shared cart confirmation snack with optional View cart action.
void showAddedToCartSnack(BuildContext context, String productName) {
  final s = context.s;
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: AppColors.primaryPurple,
      duration: const Duration(milliseconds: 2200),
      action: SnackBarAction(
        label: s.viewCart,
        textColor: AppColors.neonPurple,
        onPressed: () => CartIconButton.open(context),
      ),
      content: Text(
        s.addedToCartSnack(productName),
        style: AppTheme.body(size: 13, color: AppColors.white),
      ),
    ),
  );
}
