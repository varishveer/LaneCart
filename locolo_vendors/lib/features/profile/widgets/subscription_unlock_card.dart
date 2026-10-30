import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../models/vendor_billing.dart';

class SubscriptionUnlockCard extends StatelessWidget {
  const SubscriptionUnlockCard({
    super.key,
    required this.billing,
  });

  final VendorBillingState billing;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final progress = billing.unitsSold / billing.subscriptionUnlockThreshold;
    final remaining = billing.unitsRemainingToUnlock;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryPurple.withValues(alpha: 0.08),
            AppColors.lavender,
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.lock_open_rounded,
                  color: AppColors.primaryPurple,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.subscriptionUnlockProgress,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 15,
                    weight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            s.unitsSoldOfTotal(
              billing.unitsSold,
              billing.subscriptionUnlockThreshold,
            ),
            style: AppTheme.body(
              size: 13,
              color: AppColors.textDark.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.white,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primaryPurple,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            remaining == 0
                ? s.subscriptionActivateNextUnit
                : remaining == 1
                    ? s.oneMoreUnitSoldAuto
                    : s.moreUnitsSoldAuto(remaining),
            style: AppTheme.body(
              size: 12.5,
              color: AppColors.textDark.withValues(alpha: 0.68),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
