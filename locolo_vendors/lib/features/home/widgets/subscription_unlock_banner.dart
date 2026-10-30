import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../profile/models/vendor_billing.dart';

class SubscriptionUnlockBanner extends StatelessWidget {
  const SubscriptionUnlockBanner({
    super.key,
    required this.billing,
  });

  final VendorBillingState billing;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final progress = billing.unitsSold / billing.subscriptionUnlockThreshold;
    final remaining = billing.unitsRemainingToUnlock;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: AppColors.primaryPurple,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    color: AppColors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.unitsSoldProgress(
                          billing.unitsSold,
                          billing.subscriptionUnlockThreshold,
                        ),
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.white,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor:
                              AppColors.white.withValues(alpha: 0.22),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.yellow,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        remaining == 1
                            ? s.oneMoreUnitAutoStart
                            : s.nMoreUnitsAutoStart(remaining),
                        style: AppTheme.body(
                          size: 11.5,
                          color: AppColors.white.withValues(alpha: 0.86),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(
          height: 1,
          thickness: 1,
          color: Color(0xFFE3E3EA),
        ),
      ],
    );
  }
}
