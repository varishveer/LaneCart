import 'package:flutter/material.dart';

import '../../../core/brand/app_brand.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/market_location_menu.dart';
import '../../../core/widgets/wishlist_icon_button.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              AppBrand.name,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.headingSerif(
                size: 24,
                color: AppColors.primaryPurple,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        const WishlistIconButton(size: 40),
        const SizedBox(width: 8),
        _MarketDropdown(
          location: location,
          markets: markets,
          onMarketSelected: onMarketSelected,
        ),
      ],
    );
  }
}

class _MarketDropdown extends StatelessWidget {
  const _MarketDropdown({
    required this.location,
    required this.markets,
    required this.onMarketSelected,
  });

  final String location;
  final List<String> markets;
  final ValueChanged<String> onMarketSelected;

  String get _shortLocation {
    final parts = location.split(',');
    return parts.first.trim();
  }

  @override
  Widget build(BuildContext context) {
    return MarketLocationMenu(
      location: location,
      markets: markets,
      onMarketSelected: onMarketSelected,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.location_on_rounded,
              size: 15,
              color: AppColors.neonPurple,
            ),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 105),
              child: Text(
                _shortLocation,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.textDark,
                  weight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 2),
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
