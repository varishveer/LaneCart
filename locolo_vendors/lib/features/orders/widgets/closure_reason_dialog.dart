import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';

Future<String?> showClosureReasonDialog(
  BuildContext context, {
  required String title,
  required String hint,
  String? confirmLabel,
}) async {
  final s = context.s;
  final controller = TextEditingController();

  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          title,
          style: AppTheme.headingSerif(
            size: 18,
            color: AppColors.primaryPurple,
            weight: FontWeight.w700,
          ),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          maxLength: 500,
          scrollPadding: AppTheme.keyboardScrollPadding,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTheme.body(size: 13, color: AppColors.textGray),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primaryPurple),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              s.back,
              style: AppTheme.body(size: 13, color: AppColors.textGray),
            ),
          ),
          PremiumButton(
            label: confirmLabel ?? s.confirm,
            size: PremiumButtonSize.compact,
            showArrow: false,
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.length < 3) return;
              Navigator.of(dialogContext).pop(reason);
            },
          ),
        ],
      );
    },
  );

  controller.dispose();
  return result;
}
