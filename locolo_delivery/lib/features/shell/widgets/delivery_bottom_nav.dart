import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

class DeliveryBottomNav extends StatelessWidget {
  const DeliveryBottomNav({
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
      (icon: Icons.home_rounded, label: s.navHome),
      (icon: Icons.payments_outlined, label: s.navCollections),
      (icon: Icons.receipt_long_rounded, label: s.navOrders),
      (icon: Icons.person_outline_rounded, label: s.navProfile),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFFFF), Color(0xFFF0F7FF)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final isActive = currentIndex == index;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTap(index),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            padding: EdgeInsets.symmetric(
                              horizontal: isActive ? 14 : 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: isActive
                                  ? const LinearGradient(
                                      colors: [
                                        AppColors.primaryPurple,
                                        AppColors.neonPurple,
                                      ],
                                    )
                                  : null,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: isActive
                                  ? [
                                      BoxShadow(
                                        color: AppColors.neonPurple
                                            .withValues(alpha: 0.35),
                                        blurRadius: 14,
                                        offset: const Offset(0, 6),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Icon(
                              item.icon,
                              size: 22,
                              color: isActive
                                  ? AppColors.white
                                  : AppColors.textGray,
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 240),
                            style: AppTheme.body(
                              size: 11,
                              color: isActive
                                  ? AppColors.primaryPurple
                                  : AppColors.textGray,
                              weight: isActive
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                            child: Text(item.label),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
