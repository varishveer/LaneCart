import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../profile/models/vendor_billing.dart';

Future<void> showSubscriptionRequiredDialog(
  BuildContext context, {
  VendorBillingState? billing,
}) {
  final isExpired = billing?.subscriptionExpired == true;
  final s = context.s;
  final title =
      isExpired ? s.subscriptionExpired : s.subscriptionRequired;
  final message = isExpired
      ? s.subscriptionExpiredBody
      : s.subscriptionRequiredBody(
          billing?.subscriptionUnlockThreshold ?? 10,
        );

  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryPurple.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isExpired ? Icons.lock_clock_rounded : Icons.payments_outlined,
                color: AppColors.primaryPurple,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTheme.body(
                  size: 18,
                  weight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: AppTheme.body(
            size: 14,
            color: AppColors.textDark.withValues(alpha: 0.72),
            height: 1.5,
          ),
        ),
        actions: [
          PremiumButton(
            label: s.close,
            size: PremiumButtonSize.compact,
            showArrow: false,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      );
    },
  );
}

@Deprecated('Use showSubscriptionRequiredDialog')
Future<void> showSubscriptionExpiredDialog(BuildContext context) {
  return showSubscriptionRequiredDialog(context);
}
