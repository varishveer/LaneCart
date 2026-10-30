import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

class HomeSupportBanner extends StatelessWidget {
  const HomeSupportBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: Icon(
              Icons.support_agent_rounded,
              size: 56,
              color: AppColors.primaryPurple.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.needHelpListings,
                style: AppTheme.body(
                  size: 15,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.supportChowkBody,
                style: AppTheme.body(size: 12, height: 1.4),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.contactLaneCartSupport,
                    style: AppTheme.body(
                      size: 13,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: AppColors.primaryPurple,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
