import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../profile/models/vendor_billing.dart';

class VendorOfflineBanner extends StatelessWidget {
  const VendorOfflineBanner({
    super.key,
    required this.billing,
    required this.onSubscribeTap,
    required this.onCatalogTap,
  });

  final VendorBillingState billing;
  final VoidCallback onSubscribeTap;
  final VoidCallback onCatalogTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final catalogIssue = billing.offlineDueToCatalog || !billing.catalogCompliant;
    final onTap = catalogIssue ? onCatalogTap : onSubscribeTap;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: const Color(0xFF2B1B3D),
          elevation: 0,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      catalogIssue
                          ? Icons.inventory_2_outlined
                          : Icons.wifi_off_rounded,
                      color: AppColors.yellow,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.offline,
                          style: AppTheme.body(
                            size: 14,
                            color: AppColors.white,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          billing.offlineBannerSubtitle(s),
                          style: AppTheme.body(
                            size: 12,
                            color: AppColors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: AppColors.white.withValues(alpha: 0.7),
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
