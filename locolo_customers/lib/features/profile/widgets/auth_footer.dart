import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Login / auth screen footer — same layout as Lane Cart Vendors landing footer.
class AuthFooter extends StatelessWidget {
  const AuthFooter({
    super.key,
    required this.onWhyLaneCart,
    required this.onTerms,
    required this.onContactSupport,
  });

  final VoidCallback onWhyLaneCart;
  final VoidCallback onTerms;
  final VoidCallback onContactSupport;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      color: AppColors.footerBg,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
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
                  Icons.shopping_bag_rounded,
                  size: 16,
                  color: AppColors.yellow,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                s.laneCartCustomers,
                style: AppTheme.headingSerif(
                  size: 16,
                  color: AppColors.primaryPurple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.empoweringCustomers,
            style: AppTheme.body(size: 12, height: 1.35),
          ),
          const SizedBox(height: 10),
          Text(
            s.guidance,
            style: AppTheme.body(
              size: 10,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.guidanceBodyCustomers,
            style: AppTheme.body(size: 11.5, height: 1.4),
          ),
          const SizedBox(height: 14),
          _LinkColumn(
            title: s.product,
            links: [
              _FooterLink(label: s.whyLaneCart, onTap: onWhyLaneCart),
              _FooterLink(label: s.termsOfService, onTap: onTerms),
              _FooterLink(label: s.contactSupportCta, onTap: onContactSupport),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.textDark,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              s.footerCopyrightCustomers,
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

class AuthBottomSupportBar extends StatelessWidget {
  const AuthBottomSupportBar({
    super.key,
    required this.onHelp,
    required this.onSupport,
  });

  final VoidCallback onHelp;
  final VoidCallback onSupport;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.borderGray)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: _SupportItem(
                icon: Icons.help_outline_rounded,
                label: s.help,
                onTap: onHelp,
              ),
            ),
            Container(
              width: 1,
              height: 28,
              color: AppColors.borderGray,
            ),
            Expanded(
              child: _SupportItem(
                icon: Icons.headset_mic_outlined,
                label: s.support,
                onTap: onSupport,
              ),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: AppColors.textGray),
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
