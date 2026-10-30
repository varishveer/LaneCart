import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

class LandingFeatures extends StatelessWidget {
  const LandingFeatures({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 20),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _CompactFeatureCard(
                icon: Icons.photo_camera_outlined,
                iconBg: const Color(0xFFEDE8F5),
                title: s.professionalPhotography,
                description: s.professionalPhotographyBody,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CompactFeatureCard(
                icon: Icons.local_shipping_outlined,
                iconBg: const Color(0xFFE8F4FD),
                title: s.smartLogistics,
                description: s.smartLogisticsBody,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CompactFeatureCard(
                icon: Icons.verified_user_outlined,
                iconBg: const Color(0xFFFFF8E1),
                iconColor: AppColors.goldBrown,
                title: s.buildLocalTrust,
                description: s.buildLocalTrustBody,
                accent: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactFeatureCard extends StatelessWidget {
  const _CompactFeatureCard({
    required this.icon,
    required this.iconBg,
    required this.title,
    required this.description,
    this.iconColor = AppColors.primaryPurple,
    this.accent = false,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String description;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent ? AppColors.yellowBadge.withValues(alpha: 0.35) : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent
              ? AppColors.yellow.withValues(alpha: 0.45)
              : AppColors.borderGray,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.headingSerif(
              size: 12.5,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              description,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                size: 10,
                color: AppColors.textGray,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
