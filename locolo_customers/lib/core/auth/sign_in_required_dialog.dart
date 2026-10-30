import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../l10n/l10n_scope.dart';
import '../profile/profile_store.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../../features/profile/sign_in_screen.dart';

/// Blocks cart / wishlist / enquiry actions until the customer has a device profile.
Future<bool> ensureSignedIn(
  BuildContext context, {
  String? message,
}) async {
  if (ApiConfig.bypassLogin || ProfileStore.instance.isSignedIn) return true;

  final resolvedMessage = message ?? context.s.signInRequiredDefaultMessage;

  final signInNow = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          dialogContext.s.signInRequiredTitle,
          style: AppTheme.headingSerif(
            size: 20,
            color: AppColors.primaryPurple,
          ),
        ),
        content: Text(
          resolvedMessage,
          style: AppTheme.body(size: 14, height: 1.4),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryPurple,
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                dialogContext.s.signInNow,
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.white,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  if (signInNow != true || !context.mounted) return false;

  await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const SignInScreen()),
  );

  if (!context.mounted) return false;
  return ProfileStore.instance.isSignedIn;
}
