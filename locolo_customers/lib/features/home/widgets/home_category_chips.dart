import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/mock/home_mock_data.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_surfaces.dart';

class HomeCategoryChips extends StatelessWidget {
  const HomeCategoryChips({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
  });

  final List<HomeCategory> categories;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category.name == selected;

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onSelected(category.name),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [
                            AppColors.primaryPurple,
                            Color(0xFF0A4A9C),
                          ],
                        )
                      : null,
                  color: isSelected ? null : AppColors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSelected
                        ? Colors.transparent
                        : const Color(0xFFE8EEF5),
                  ),
                  boxShadow: isSelected
                      ? AppSurfaces.softLiftRoundTinted(
                          AppColors.primaryPurple,
                        )
                      : AppSurfaces.softLiftRound,
                ),
                child: Row(
                  children: [
                    Icon(
                      category.icon,
                      size: 14,
                      color: isSelected ? AppColors.white : AppColors.textGray,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.browseCategoryLabel(category.name),
                      style: AppTheme.body(
                        size: 12,
                        color:
                            isSelected ? AppColors.white : AppColors.textDark,
                        weight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
