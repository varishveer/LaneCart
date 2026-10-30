import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/market_location_menu.dart';
import '../../../core/widgets/wishlist_icon_button.dart';

/// Enquiry tab identity — distinct from Home / Explore.
class EnquiryMasthead extends StatelessWidget {
  const EnquiryMasthead({
    super.key,
    required this.location,
    required this.markets,
    required this.onMarketSelected,
  });

  final String location;
  final List<String> markets;
  final ValueChanged<String> onMarketSelected;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final marketShort = location.split(',').first.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE8F8FF),
            Color(0xFFF4F8FC),
            Color(0xFFEAF4FC),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.navEnquiry,
                      style: AppTheme.headingSerif(
                        size: 32,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.enquiryMastheadSubtitle(marketShort),
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textGray,
                        height: 1.4,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const WishlistIconButton(size: 40),
              const SizedBox(width: 6),
              _MarketChip(
                location: location,
                markets: markets,
                onMarketSelected: onMarketSelected,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MarketChip extends StatelessWidget {
  const _MarketChip({
    required this.location,
    required this.markets,
    required this.onMarketSelected,
  });

  final String location;
  final List<String> markets;
  final ValueChanged<String> onMarketSelected;

  String get _short => location.split(',').first.trim();

  @override
  Widget build(BuildContext context) {
    return MarketLocationMenu(
      location: location,
      markets: markets,
      onMarketSelected: onMarketSelected,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD6E4F0)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 16,
              color: AppColors.neonPurple,
            ),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 95),
              child: Text(
                _short,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: AppColors.primaryPurple,
            ),
          ],
        ),
      ),
    );
  }
}
