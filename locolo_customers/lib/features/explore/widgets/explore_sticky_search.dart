import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Search-only sticky header for Explore (categories live below as mosaic).
class ExploreStickySearchDelegate extends SliverPersistentHeaderDelegate {
  ExploreStickySearchDelegate({required this.search});

  final Widget search;

  static const double extent = 68;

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
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: search,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant ExploreStickySearchDelegate oldDelegate) {
    return oldDelegate.search != search;
  }
}
