import 'package:flutter/material.dart';

import '../../../core/cart/cart_store.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

class CustomerBottomNav extends StatelessWidget {
  const CustomerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final items = [
      (icon: Icons.home_rounded, outline: Icons.home_outlined, label: s.navHome),
      (
        icon: Icons.explore_rounded,
        outline: Icons.explore_outlined,
        label: s.navExplore
      ),
      (
        icon: Icons.shopping_bag_rounded,
        outline: Icons.shopping_bag_outlined,
        label: s.navCart
      ),
      (
        icon: Icons.manage_search_rounded,
        outline: Icons.manage_search_rounded,
        label: s.navEnquiry
      ),
      (
        icon: Icons.person_rounded,
        outline: Icons.person_outline_rounded,
        label: s.navProfile
      ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.06),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withValues(alpha: 0.1),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ListenableBuilder(
            listenable: CartStore.instance,
            builder: (context, _) {
              final cartCount = CartStore.instance.itemCount;
              return Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final isActive = currentIndex == index;
                  final isCart = index == 2;

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.primaryPurple
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                AnimatedScale(
                                  scale: isActive ? 1.05 : 1,
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutBack,
                                  child: Icon(
                                    isActive ? item.icon : item.outline,
                                    size: 21,
                                    color: isActive
                                        ? AppColors.white
                                        : AppColors.textGray,
                                  ),
                                ),
                                if (isCart && cartCount > 0)
                                  Positioned(
                                    top: -4,
                                    right: -8,
                                    child: Container(
                                      constraints: const BoxConstraints(
                                        minWidth: 14,
                                        minHeight: 14,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? AppColors.neonPurple
                                            : AppColors.primaryPurple,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: isActive
                                              ? AppColors.primaryPurple
                                              : AppColors.white,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Text(
                                        cartCount > 99 ? '99+' : '$cartCount',
                                        textAlign: TextAlign.center,
                                        style: AppTheme.body(
                                          size: 8,
                                          color: AppColors.white,
                                          weight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              style: AppTheme.body(
                                size: 10,
                                color: isActive
                                    ? AppColors.white
                                    : AppColors.textGray,
                                weight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                              child: Text(item.label),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ),
    );
  }
}
