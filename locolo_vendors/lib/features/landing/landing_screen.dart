import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../profile/help_support_screen.dart';
import '../profile/models/help_support_content.dart';
import 'widgets/landing_features.dart';
import 'widgets/landing_footer.dart';
import 'widgets/landing_header.dart';
import 'widgets/landing_hero.dart';
import 'widgets/landing_pricing.dart';
import 'widgets/why_lane_cart_sheet.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final _scrollController = ScrollController();
  final _pricingKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToPricing() {
    final pricingContext = _pricingKey.currentContext;
    if (pricingContext == null) return;

    Scrollable.ensureVisible(
      pricingContext,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeInOutCubic,
      alignment: 0.08,
    );
  }

  void _openSupport() {
    Navigator.of(context).push(
      SmoothPageRoute(
        page: const HelpSupportScreen(scope: HelpSupportScope.support),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const LandingHeader(),
                      const LandingHero(),
                      const SizedBox(height: 12),
                      KeyedSubtree(
                        key: _pricingKey,
                        child: const LandingPricing(),
                      ),
                      const SizedBox(height: 12),
                      const LandingFeatures(),
                      const SizedBox(height: 24),
                      LandingFooter(
                        onWhyLaneCart: () => showWhyLaneCartSheet(context),
                        onPricingPlans: _scrollToPricing,
                        onContactSupport: _openSupport,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _BottomSupportBar(onSupportTap: _openSupport),
        ],
      ),
    );
  }
}

class _BottomSupportBar extends StatelessWidget {
  const _BottomSupportBar({required this.onSupportTap});

  final VoidCallback onSupportTap;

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
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _SupportItem(
              icon: Icons.help_outline_rounded,
              label: s.help,
              onTap: () {
                Navigator.of(context).push(
                  SmoothPageRoute(
                    page: const HelpSupportScreen(scope: HelpSupportScope.help),
                  ),
                );
              },
            ),
            Container(width: 1, height: 20, color: AppColors.borderGray),
            _SupportItem(
              icon: Icons.headset_mic_outlined,
              label: s.supportLabel,
              onTap: onSupportTap,
            ),
          ],
        ),
      ),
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
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.textGray),
            const SizedBox(width: 6),
            Text(label, style: AppTheme.body(size: 13, color: AppColors.textGray)),
          ],
        ),
      ),
    );
  }
}
