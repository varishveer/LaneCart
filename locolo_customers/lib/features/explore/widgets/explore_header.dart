import 'package:flutter/material.dart';

import '../../../core/config/app_categories.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/mock/home_mock_data.dart';
import '../../../core/motion/pressable_scale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_surfaces.dart';

/// Asymmetric category mosaic — Explore's main visual browse surface.
class ExploreCategoryMosaic extends StatelessWidget {
  const ExploreCategoryMosaic({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<HomeCategory> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    if (categories.length < 5) {
      return _UniformFallback(
        categories: categories,
        selected: selected,
        onSelected: onSelected,
      );
    }

    final top = categories.take(2).toList();
    final bottom = categories.skip(2).take(3).toList();

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < top.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _LaneTile(
                  category: top[i],
                  selected: selected == top[i].name,
                  tall: true,
                  onTap: () => onSelected(
                    selected == top[i].name ? null : top[i].name,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < bottom.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: _LaneTile(
                  category: bottom[i],
                  selected: selected == bottom[i].name,
                  tall: false,
                  onTap: () => onSelected(
                    selected == bottom[i].name ? null : bottom[i].name,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _UniformFallback extends StatelessWidget {
  const _UniformFallback({
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<HomeCategory> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final category in categories)
          SizedBox(
            width: (MediaQuery.sizeOf(context).width - 42) / 2,
            child: _LaneTile(
              category: category,
              selected: selected == category.name,
              tall: false,
              onTap: () => onSelected(
                selected == category.name ? null : category.name,
              ),
            ),
          ),
      ],
    );
  }
}

class _LaneTile extends StatelessWidget {
  const _LaneTile({
    required this.category,
    required this.selected,
    required this.tall,
    required this.onTap,
  });

  final HomeCategory category;
  final bool selected;
  final bool tall;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppCategories.colorFor(category.name);
    final label = context.s.browseCategoryLabel(category.name);

    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        height: tall ? 118 : 96,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: selected
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primaryPurple,
                    Color(0xFF0A4A9C),
                    AppColors.royalBlue,
                  ],
                ),
                boxShadow: AppSurfaces.softLiftStrong,
              )
            : BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accent,
                    AppColors.white,
                  ],
                ),
                border: Border.all(color: const Color(0xFFE2EBF3)),
                boxShadow: AppSurfaces.softLift,
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: tall ? 42 : 36,
              height: tall ? 42 : 36,
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.white.withValues(alpha: 0.16)
                    : AppColors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                category.icon,
                size: tall ? 22 : 18,
                color: selected ? AppColors.white : AppColors.primaryPurple,
              ),
            ),
            const Spacer(),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                size: tall ? 12.5 : 11,
                color: selected ? AppColors.white : AppColors.textDark,
                weight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Legacy name kept for any remaining imports.
typedef ExploreCategoryGrid = ExploreCategoryMosaic;
