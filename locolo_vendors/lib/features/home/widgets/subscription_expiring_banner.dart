import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../profile/models/vendor_billing.dart';

class SubscriptionExpiringBanner extends StatelessWidget {
  const SubscriptionExpiringBanner({
    super.key,
    required this.billing,
    this.onTap,
  });

  final VendorBillingState billing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final days = billing.subscriptionExpiringInDays ?? 0;
    final dayLabel = days == 1 ? s.oneDay : s.nDays(days);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: const Color(0xFFFFF8E1),
          elevation: 0,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.timer_outlined,
                      size: 18,
                      color: AppColors.goldBrown,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.subscriptionExpiringIn(dayLabel),
                      style: AppTheme.body(
                        size: 13.5,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: AppColors.textDark.withValues(alpha: 0.5),
                    ),
                ],
              ),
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
