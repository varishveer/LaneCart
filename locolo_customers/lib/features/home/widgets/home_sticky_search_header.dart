import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Sticky search + category chips header for Home.
class HomeStickySearchDelegate extends SliverPersistentHeaderDelegate {
  HomeStickySearchDelegate({
    required this.search,
    required this.chips,
  });

  final Widget search;
  final Widget chips;

  static const double extent = 122;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xF2F4F8FC),
        boxShadow: shrinkOffset > 2
            ? [
                BoxShadow(
                  color: AppColors.primaryPurple.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            search,
            const SizedBox(height: 12),
            chips,
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant HomeStickySearchDelegate oldDelegate) {
    return oldDelegate.search != search || oldDelegate.chips != chips;
  }
}
