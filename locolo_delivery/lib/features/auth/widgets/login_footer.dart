import 'package:flutter/material.dart';

import '../../../core/brand/app_brand.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

class LoginFooter extends StatelessWidget {
  const LoginFooter({
    super.key,
    required this.onWhyLaneCart,
    required this.onHowItWorks,
    required this.onContactSupport,
  });

  final VoidCallback onWhyLaneCart;
  final VoidCallback onHowItWorks;
  final VoidCallback onContactSupport;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.footerBg,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.delivery_dining_rounded,
                  size: 16,
                  color: AppColors.yellow,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppBrand.partnerName,
                style: AppTheme.headingSerif(
                  size: 16,
                  color: AppColors.primaryPurple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Empowering riders to deliver quickly and earn more locally.',
            style: AppTheme.body(
              size: 12,
              color: AppColors.textGray,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'GUIDANCE',
            style: AppTheme.body(
              size: 10,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Use the product links below to learn about Lane Cart Delivery, '
            'how orders work, or reach our support team.',
            style: AppTheme.body(
              size: 11.5,
              color: AppColors.textGray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          _LinkColumn(
            title: 'PRODUCT',
            links: [
              _FooterLink(label: context.s.whyLaneCart, onTap: onWhyLaneCart),
              _FooterLink(
                label: context.s.howDeliveriesWork,
                onTap: onHowItWorks,
              ),
              _FooterLink(
                label: context.s.contactSupport,
                onTap: onContactSupport,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.textDark,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '© 2026 ${AppBrand.partnerName}. All rights reserved.',
              textAlign: TextAlign.center,
              style: AppTheme.body(
                size: 11,
                color: AppColors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LoginBottomSupportBar extends StatelessWidget {
  const LoginBottomSupportBar({
    super.key,
    required this.onHelp,
    required this.onSupport,
  });

  final VoidCallback onHelp;
  final VoidCallback onSupport;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.borderGray.withValues(alpha: 0.8)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _SupportItem(
              icon: Icons.help_outline_rounded,
              label: context.s.help,
              onTap: onHelp,
            ),
            Container(width: 1, height: 20, color: AppColors.borderGray),
            _SupportItem(
              icon: Icons.headset_mic_outlined,
              label: context.s.support,
              onTap: onSupport,
            ),
          ],
        ),
      ),
    );
  }
}

class _FooterLink {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;
}

class _LinkColumn extends StatelessWidget {
  const _LinkColumn({required this.title, required this.links});

  final String title;
  final List<_FooterLink> links;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTheme.body(
            size: 11,
            color: AppColors.primaryPurple,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        ...links.map(
          (link) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: InkWell(
              onTap: link.onTap,
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  link.label,
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.textDark,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SupportItem extends StatelessWidget {
  const _SupportItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.textGray),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTheme.body(
                size: 13,
                color: AppColors.textGray,
                weight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
