import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../models/vendor_billing.dart';

Future<void> showSubscriptionActivePlanDialog(
  BuildContext context, {
  required VendorBillingState billing,
}) {
  final s = context.s;
  final days = billing.subscriptionDaysUntilExpiry ?? 0;
  final daysLabel = days == 1 ? s.oneDay : s.nDays(days);
  final inRenewalWindow = billing.canRenewOrSwitchNow;

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        s.planStillActive,
        style: AppTheme.headingSerif(
          size: 20,
          color: AppColors.primaryPurple,
          weight: FontWeight.w700,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            inRenewalWindow ? s.renewWindowOpenBody : s.planStillActiveBody,
            style: AppTheme.body(size: 14, height: 1.45),
          ),
          const SizedBox(height: 14),
          _InfoTile(
            label: s.expiresOn,
            value: billing.formattedSubscriptionExpiryDate(s),
          ),
          const SizedBox(height: 10),
          _InfoTile(
            label: s.timeLeftRepurchase,
            value: days > 0 ? daysLabel : s.expiresToday,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(
            s.ok,
            style: AppTheme.body(
              size: 14,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.body(
              size: 12,
              color: AppColors.textGray,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTheme.body(
              size: 15,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
