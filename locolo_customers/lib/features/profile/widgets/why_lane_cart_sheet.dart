import 'package:flutter/material.dart';

import '../../../core/brand/app_brand.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

Future<void> showWhyLaneCartSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _WhyLaneCartSheet(),
  );
}

class _WhyLaneCartSheet extends StatelessWidget {
  const _WhyLaneCartSheet();

  List<_Benefit> _benefitsFor(AppStrings s) => [
        _Benefit(
          icon: Icons.storefront_rounded,
          iconBg: const Color(0xFFE8F4FF),
          title: s.whyBenefitLocalShops,
          description: s.whyBenefitLocalShopsBody,
        ),
        _Benefit(
          icon: Icons.local_shipping_outlined,
          iconBg: const Color(0xFFE8F8F0),
          title: s.whyBenefitNextDay,
          description: s.whyBenefitNextDayBody,
        ),
        _Benefit(
          icon: Icons.photo_camera_outlined,
          iconBg: const Color(0xFFFFF8E1),
          title: s.whyBenefitRealPhotos,
          description: s.whyBenefitRealPhotosBody,
        ),
        _Benefit(
          icon: Icons.payments_outlined,
          iconBg: const Color(0xFFEDE8F5),
          title: s.whyBenefitFairPrice,
          description: s.whyBenefitFairPriceBody,
        ),
        _Benefit(
          icon: Icons.support_agent_rounded,
          iconBg: const Color(0xFFE3F2FD),
          title: s.whyBenefitSupport,
          description: s.whyBenefitSupportBody,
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
              color: Color(0x22052659),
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
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.whyLaneCart,
                      style: AppTheme.headingSerif(
                        size: 22,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Text(
                s.whyLaneCartCustomersIntro,
                style: AppTheme.body(size: 13, height: 1.4),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                itemCount: benefits.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = benefits[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.borderGray),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: item.iconBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            item.icon,
                            color: AppColors.primaryPurple,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: AppTheme.body(
                                  size: 14,
                                  color: AppColors.textDark,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.description,
                                style: AppTheme.body(
                                  size: 12.5,
                                  height: 1.35,
                                  color: AppColors.textGray,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                16 + media.padding.bottom,
              ),
              child: Text(
                '${AppBrand.name} · ${AppBrand.market}',
                textAlign: TextAlign.center,
                style: AppTheme.body(size: 11),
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
  });

  final IconData icon;
  final Color iconBg;
  final String title;
  final String description;
}
