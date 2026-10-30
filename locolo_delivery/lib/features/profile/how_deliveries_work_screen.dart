import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import 'widgets/profile_sub_screen.dart';

class HowDeliveriesWorkScreen extends StatelessWidget {
  const HowDeliveriesWorkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final steps = [
      ('1', s.stepGoOnline, s.stepGoOnlineBody),
      ('2', s.stepGetRequest, s.stepGetRequestBody),
      ('3', s.stepAccept, s.stepAcceptBody),
      ('4', s.stepPickup, s.stepPickupBody),
      ('5', s.stepDeliver, s.stepDeliverBody),
      ('6', s.stepCollect, s.stepCollectBody),
    ];

    return ProfileSubScreenScaffold(
      title: s.howDeliveriesWork,
      children: [
        ProfileNoteCard(
          text: s.howDeliveriesNote,
        ),
        for (final step in steps)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.white, AppColors.lavender],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.primaryPurple.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primaryPurple, AppColors.neonPurple],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      step.$1,
                      style: AppTheme.body(
                        size: 14,
                        color: AppColors.white,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.$2,
                          style: AppTheme.body(
                            size: 15,
                            color: AppColors.textDark,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          step.$3,
                          style: AppTheme.body(
                            size: 13,
                            color: AppColors.textGray,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
