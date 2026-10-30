import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Visible auth / form feedback (snackbar). Prefer this over silently disabling buttons.
void showAppWarning(
  BuildContext context,
  String message, {
  bool error = true,
}) {
  final text = message.trim();
  if (text.isEmpty || !context.mounted) return;

  ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) {
    try {
      messenger = ScaffoldMessenger.maybeOf(
        Navigator.of(context, rootNavigator: true).context,
      );
    } catch (_) {
      return;
    }
  }
  if (messenger == null) return;

  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor:
          error ? const Color(0xFFE53935) : AppColors.primaryPurple,
      content: Text(
        text,
        style: AppTheme.body(size: 13, color: AppColors.white),
      ),
    ),
  );
}
