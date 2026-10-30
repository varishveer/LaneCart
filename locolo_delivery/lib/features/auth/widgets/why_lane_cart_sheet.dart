import 'package:flutter/material.dart';

import '../../../core/brand/app_brand.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

Future<void> showWhyLaneCartSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (context) => const _WhyLaneCartSheet(),
  );
}

class _WhyLaneCartSheet extends StatelessWidget {
  const _WhyLaneCartSheet();

  static const _benefits = [
    (
      Icons.wifi_tethering_rounded,
      Color(0xFFE8F9FF),
      'Local delivery demand',
      'Get delivery requests from nearby Lucknow shops when you go ONLINE.',
    ),
    (
      Icons.route_rounded,
      Color(0xFFE8FFF6),
      'Clear pickup & drop',
      'Every order shows vendor pickup and customer drop with Google Maps routes.',
    ),
    (
      Icons.payments_outlined,
      Color(0xFFFFF8E1),
      'Fair local earnings',
      'Earn on completed deliveries with simple daily settlement to your bank/UPI.',
    ),
    (
      Icons.verified_user_outlined,
      Color(0xFFEDE8F5),
      'Trusted partner flow',
      'Admin-approved riders get live orders. Preview mode lets you explore before approval.',
    ),
    (
      Icons.support_agent_rounded,
      Color(0xFFE8F4FD),
      'Support when you need it',
      'Call or WhatsApp Lane Cart support for order, payout, or account help.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * (2 / 3);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.white, AppColors.lavender],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Color(0x33052659),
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
                          'Why Lane Cart',
                          style: AppTheme.headingSerif(
                            size: 22,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Benefits of joining ${AppBrand.partnerName}',
                          style: AppTheme.body(
                            size: 12.5,
                            color: AppColors.textGray,
                            height: 1.35,
                          ),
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
                itemCount: _benefits.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = _benefits[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.borderGray.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: item.$2,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item.$1,
                            size: 20,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.$3,
                                style: AppTheme.body(
                                  size: 13.5,
                                  weight: FontWeight.w700,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.$4,
                                style: AppTheme.body(
                                  size: 12,
                                  color: AppColors.textGray,
                                  height: 1.4,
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
          ],
        ),
      ),
    );
  }
}
