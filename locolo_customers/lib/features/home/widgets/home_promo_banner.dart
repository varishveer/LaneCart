import 'package:flutter/material.dart';

import '../../../core/brand/app_brand.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Single non-actionable promo banner.
///
/// Client image: place file at [AppBrand.homePromoBannerAsset]
/// (`assets/images/home_promo_banner.png`). Until then a static
/// brand fallback is shown.
class HomePromoBanner extends StatelessWidget {
  const HomePromoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: AspectRatio(
        aspectRatio: 16 / 7.6,
        child: Image.asset(
          AppBrand.homePromoBannerAsset,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => const _PromoBannerFallback(),
        ),
      ),
    );
  }
}

class _PromoBannerFallback extends StatelessWidget {
  const _PromoBannerFallback();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF041E42),
            AppColors.primaryPurple,
            AppColors.royalBlue,
            Color(0xFF0090E0),
          ],
          stops: [0.0, 0.35, 0.7, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -24,
            top: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            left: -16,
            bottom: -28,
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.neonPurple.withValues(alpha: 0.16),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  AppBrand.name,
                  style: AppTheme.headingSerif(
                    size: 26,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.s
                      .heritageFindsFrom(AppBrand.market.split(',').first),
                  style: AppTheme.body(
                    size: 12.5,
                    color: AppColors.white.withValues(alpha: 0.88),
                    height: 1.35,
                    weight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  context.s.promoImageComingSoon,
                  style: AppTheme.body(
                    size: 11,
                    color: AppColors.white.withValues(alpha: 0.7),
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
