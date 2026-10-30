import 'package:flutter/material.dart';

import '../browse/browse_store.dart';
import '../config/app_categories.dart';
import '../l10n/l10n_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'keyboard_safe_sheet.dart';
import 'premium_button.dart';

Future<void> showProductFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return keyboardSafeSheet(
        context: context,
        heightFraction: 0.52,
        minHeight: 320,
        child: const _ProductFilterSheet(),
      );
    },
  );
}

class _ProductFilterSheet extends StatefulWidget {
  const _ProductFilterSheet();

  @override
  State<_ProductFilterSheet> createState() => _ProductFilterSheetState();
}

class _ProductFilterSheetState extends State<_ProductFilterSheet> {
  late ProductFilters _draft;
  late String _category;
  late RangeValues _price;

  @override
  void initState() {
    super.initState();
    final store = BrowseStore.instance;
    _draft = store.filters;
    _category = store.category;
    _price = RangeValues(
      store.filters.minPrice.clamp(0, 10000),
      store.filters.maxPrice.clamp(0, 10000),
    );
  }

  void _apply() {
    BrowseStore.instance.setCategory(_category);
    BrowseStore.instance.setFilters(
      _draft.copyWith(
        minPrice: _price.start.roundToDouble(),
        maxPrice: _price.end.roundToDouble(),
      ),
    );
    Navigator.of(context).pop();
  }

  void _reset() {
    setState(() {
      _draft = ProductFilters.defaults;
      _category = AppCategories.all;
      _price = const RangeValues(0, 10000);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderGray,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.filters,
                        style: AppTheme.headingSerif(
                          size: 22,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _reset,
                      child: Text(
                        s.reset,
                        style: AppTheme.body(
                          size: 13,
                          color: AppColors.neonPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  children: [
                    Text(
                      s.category,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in AppCategories.currentChips)
                          _ChipChoice(
                            label: s.browseCategoryLabel(item.name),
                            selected: _category == item.name,
                            onTap: () => setState(() => _category = item.name),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      s.priceRange,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${_price.start.round()} – ₹${_price.end.round()}',
                      style: AppTheme.body(
                        size: 12,
                        color: AppColors.textGray,
                        weight: FontWeight.w600,
                      ),
                    ),
                    RangeSlider(
                      values: _price,
                      min: 0,
                      max: 10000,
                      divisions: 100,
                      activeColor: AppColors.primaryPurple,
                      inactiveColor:
                          AppColors.primaryPurple.withValues(alpha: 0.15),
                      labels: RangeLabels(
                        '₹${_price.start.round()}',
                        '₹${_price.end.round()}',
                      ),
                      onChanged: (value) => setState(() => _price = value),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.sortBy,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ChipChoice(
                          label: s.sortPopular,
                          selected: _draft.sort == ProductSort.popular,
                          onTap: () => setState(
                            () => _draft = _draft.copyWith(
                              sort: ProductSort.popular,
                            ),
                          ),
                        ),
                        _ChipChoice(
                          label: s.sortPriceLowHigh,
                          selected: _draft.sort == ProductSort.priceLowHigh,
                          onTap: () => setState(
                            () => _draft = _draft.copyWith(
                              sort: ProductSort.priceLowHigh,
                            ),
                          ),
                        ),
                        _ChipChoice(
                          label: s.sortPriceHighLow,
                          selected: _draft.sort == ProductSort.priceHighLow,
                          onTap: () => setState(
                            () => _draft = _draft.copyWith(
                              sort: ProductSort.priceHighLow,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: _draft.inStockOnly,
                      activeThumbColor: AppColors.primaryPurple,
                      activeTrackColor:
                          AppColors.primaryPurple.withValues(alpha: 0.45),
                      title: Text(
                        s.inStockOnly,
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.textDark,
                          weight: FontWeight.w600,
                        ),
                      ),
                      onChanged: (value) {
                        setState(
                          () => _draft = _draft.copyWith(inStockOnly: value),
                        );
                      },
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: PremiumButton(
                    label: s.showResults,
                    expanded: true,
                    showArrow: false,
                    onPressed: _apply,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}

class _ChipChoice extends StatelessWidget {
  const _ChipChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryPurple : AppColors.lavender,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? AppColors.primaryPurple
                  : AppColors.primaryPurple.withValues(alpha: 0.08),
            ),
          ),
          child: Text(
            label,
            style: AppTheme.body(
              size: 12,
              color: selected ? AppColors.white : AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
