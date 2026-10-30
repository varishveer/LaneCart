import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_surfaces.dart';

/// Placeholder product grid used while marketplace loads.
class ProductGridSkeleton extends StatefulWidget {
  const ProductGridSkeleton({super.key, this.count = 4});

  final int count;

  @override
  State<ProductGridSkeleton> createState() => _ProductGridSkeletonState();
}

class _ProductGridSkeletonState extends State<ProductGridSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final t = 0.45 + (_pulse.value * 0.35);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.count,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.68,
          ),
          itemBuilder: (context, index) {
            return Container(
              decoration: AppSurfaces.productCard(),
              padding: const EdgeInsets.all(4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.lavender.withValues(alpha: t),
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    flex: 3,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Bone(width: double.infinity, height: 12, alpha: t),
                          const SizedBox(height: 8),
                          _Bone(width: 90, height: 10, alpha: t),
                          const Spacer(),
                          Row(
                            children: [
                              _Bone(width: 54, height: 14, alpha: t),
                              const Spacer(),
                              _Bone(width: 48, height: 24, alpha: t, radius: 999),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _Bone extends StatelessWidget {
  const _Bone({
    required this.width,
    required this.height,
    required this.alpha,
    this.radius = 8,
  });

  final double width;
  final double height;
  final double alpha;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.lavender.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
