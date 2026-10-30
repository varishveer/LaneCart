import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';

Future<void> showWhyLaneCartSheet(BuildContext context) {
  return showPremiumSheet<void>(
    context: context,
    builder: (context) => const _WhyLaneCartSheet(),
  );
}

class _WhyLaneCartSheet extends StatelessWidget {
  const _WhyLaneCartSheet();

  List<_Benefit> _benefitsFor(AppStrings s) => [
        _Benefit(
          icon: Icons.storefront_rounded,
          iconBg: const Color(0xFFEDE8F5),
          title: s.benefitSellOnline,
          description: s.benefitSellOnlineBody,
        ),
        _Benefit(
          icon: Icons.photo_camera_outlined,
          iconBg: const Color(0xFFE8F4FD),
          title: s.professionalPhotography,
          description: s.benefitPhotosBody,
        ),
        _Benefit(
          icon: Icons.local_shipping_outlined,
          iconBg: const Color(0xFFE8F4FD),
          title: s.benefitSmartLogistics,
          description: s.smartLogisticsBody,
        ),
        _Benefit(
          icon: Icons.insights_outlined,
          iconBg: const Color(0xFFFFF8E1),
          iconColor: AppColors.goldBrown,
          title: s.benefitAnalytics,
          description: s.benefitAnalyticsBody,
        ),
        _Benefit(
          icon: Icons.verified_user_outlined,
          iconBg: const Color(0xFFF3E8FF),
          title: s.buildLocalTrust,
          description: s.benefitTrustBody,
        ),
        _Benefit(
          icon: Icons.layers_outlined,
          iconBg: const Color(0xFFEDE8F5),
          title: s.benefitFlexiblePricing,
          description: s.benefitFlexiblePricingBody,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final benefits = _benefitsFor(s);
    final media = MediaQuery.of(context);
    final sheetHeight = media.size.height * (2 / 3);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: sheetHeight,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.white, AppColors.lavender],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Color(0x332E005C),
              blurRadius: 28,
              offset: Offset(0, -8),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderGray,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.whyLaneCart,
                          style: AppTheme.headingSerif(size: 22),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.benefitsOfJoining,
                          style: AppTheme.body(size: 12.5, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textGray,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: benefits.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final benefit = benefits[index];
                  return _BenefitTile(benefit: benefit);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Benefit {
  const _Benefit({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.description,
    this.iconColor,
  });

  final IconData icon;
  final Color iconBg;
  final String title;
  final String description;
  final Color? iconColor;
}

class _BenefitTile extends StatelessWidget {
  const _BenefitTile({required this.benefit});

  final _Benefit benefit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderGray.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: benefit.iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              benefit.icon,
              size: 20,
              color: benefit.iconColor ?? AppColors.primaryPurple,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  benefit.title,
                  style: AppTheme.body(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  benefit.description,
                  style: AppTheme.body(size: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
