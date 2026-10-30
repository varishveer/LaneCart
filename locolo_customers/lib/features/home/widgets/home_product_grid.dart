import 'package:flutter/material.dart';

import '../../../core/config/app_categories.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/mock/home_mock_data.dart';
import '../../../core/motion/pressable_scale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/widgets/product_heart_button.dart';

class HomeProductGrid extends StatelessWidget {
  const HomeProductGrid({
    super.key,
    required this.products,
    required this.onProductTap,
    required this.onAddTap,
  });

  final List<HomeProduct> products;
  final ValueChanged<HomeProduct> onProductTap;
  final ValueChanged<HomeProduct> onAddTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const crossAxisCount = 2;
        const spacing = 8.0;
        const pad = 4.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (crossAxisCount - 1)) /
                crossAxisCount;
        final mediaWidth = cardWidth - (pad * 2);
        // Shorter media + taller footer so product name doesn't clip
        final mediaHeight = mediaWidth * 1.05;
        final cardHeight = pad + mediaHeight + 90;
        final aspectRatio = cardWidth / cardHeight;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          itemCount: products.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: spacing,
            crossAxisSpacing: spacing,
            childAspectRatio: aspectRatio,
          ),
          itemBuilder: (context, index) {
            final product = products[index];
            return _CustomerProductCard(
              key: ValueKey('product-card-${product.identity}'),
              product: product,
              onTap: () => onProductTap(product),
              onAddTap: () => onAddTap(product),
            );
          },
        );
      },
    );
  }
}

class _CustomerProductCard extends StatelessWidget {
  const _CustomerProductCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAddTap,
  });

  final HomeProduct product;
  final VoidCallback onTap;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = !product.isPurchasable;
    final canAdd = product.canAddToCart;
    final heroTag = 'product-image-${product.identity}';

    return PressableScale(
      onTap: onTap,
      scale: 0.975,
      child: Container(
        decoration: AppSurfaces.productCard(),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: AspectRatio(
                aspectRatio: 1 / 1.05,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: heroTag,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                product.imageColor,
                                Color.lerp(
                                      product.imageColor,
                                      const Color(0xFFDCEEFF),
                                      0.45,
                                    ) ??
                                    AppColors.lavender,
                              ],
                            ),
                          ),
                          child: product.galleryUrls.isNotEmpty
                              ? AppNetworkImage(
                                  url: product.galleryUrls.first,
                                  cacheWidth: 400,
                                  cacheHeight: 400,
                                  fit: BoxFit.cover,
                                  errorWidget: _ImageFallback(
                                    category: product.category,
                                  ),
                                )
                              : _ImageFallback(category: product.category),
                        ),
                      ),
                      const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x14000000),
                                Colors.transparent,
                                Color(0x33052659),
                              ],
                              stops: [0.0, 0.45, 1.0],
                            ),
                          ),
                        ),
                      ),
                      if (isOutOfStock)
                        ColoredBox(
                          color: Colors.black.withValues(alpha: 0.35),
                          child: Center(
                            child: Container(
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                context.s.outOfStockBadge.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  size: 9,
                                  color: AppColors.textDark,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (product.badge != null && !isOutOfStock)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 100),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: AppSurfaces.softLiftRound,
                            ),
                            child: Text(
                              context.s
                                  .productBadgeLabel(product.badge!)
                                  .toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                size: 8.5,
                                color: AppColors.primaryPurple,
                                weight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: ProductHeartButton(
                          product: product,
                          size: 34,
                          iconSize: 16,
                          frosted: true,
                        ),
                      ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 140),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.42),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Text(
                              product.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                size: 9.5,
                                color: AppColors.white,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            size: 13,
                            color: AppColors.textDark,
                            weight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: AppTheme.numberText(
                            '₹${_formatPrice(product.price)}',
                            size: 15,
                            color: AppColors.primaryPurple,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (canAdd)
                          GestureDetector(
                            onTap: onAddTap,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF052659),
                                    Color(0xFF0A4A9C),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: AppSurfaces.softLiftRoundTinted(
                                  AppColors.primaryPurple,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.add_rounded,
                                    size: 14,
                                    color: AppColors.white,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    context.s.addShort,
                                    style: AppTheme.body(
                                      size: 11,
                                      color: AppColors.white,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.55),
          shape: BoxShape.circle,
        ),
        child: Icon(
          AppCategories.iconFor(category),
          size: 26,
          color: AppColors.primaryPurple.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
