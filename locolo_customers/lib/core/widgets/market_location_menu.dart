import 'package:flutter/material.dart';

import '../brand/app_brand.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Shared market picker: live markets switch; others show Coming soon
/// and snap selection back to [AppBrand.market] (Aminabad).
class MarketLocationMenu extends StatelessWidget {
  const MarketLocationMenu({
    super.key,
    required this.location,
    required this.markets,
    required this.onMarketSelected,
    required this.child,
    this.offset = const Offset(0, 44),
  });

  final String location;
  final List<String> markets;
  final ValueChanged<String> onMarketSelected;
  final Widget child;
  final Offset offset;

  void _onSelected(BuildContext context, String market) {
    onMarketSelected(market);
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: (market) => _onSelected(context, market),
      offset: offset,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: AppColors.white,
      elevation: 8,
      shadowColor: AppColors.primaryPurple.withValues(alpha: 0.18),
      itemBuilder: (context) {
        final shortCurrent = location.split(',').first.trim().toLowerCase();
        return [
          for (final market in markets)
            PopupMenuItem<String>(
              value: market,
              child: Row(
                children: [
                  Icon(
                    market.split(',').first.trim().toLowerCase() == 'all markets' ||
                            market.toLowerCase() == 'all'
                        ? Icons.storefront_rounded
                        : market.split(',').first.trim().toLowerCase() == shortCurrent
                            ? Icons.location_on_rounded
                            : Icons.location_on_outlined,
                    size: 18,
                    color: market.split(',').first.trim().toLowerCase() == shortCurrent
                        ? AppColors.neonPurple
                        : AppColors.textGray,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      market.split(',').first.trim(),
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textDark,
                        weight: market.split(',').first.trim().toLowerCase() == shortCurrent
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (market.split(',').first.trim().toLowerCase() == shortCurrent) ...[
                    const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: AppColors.primaryPurple,
                    ),
                  ],
                ],
              ),
            ),
        ];
      },
      child: child,
    );
  }
}
