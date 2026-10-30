import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_product_card.dart';
import 'product_details_sheet.dart';

class ProductItem {
  const ProductItem({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.color,
    required this.description,
    required this.images,
    this.imageUrl,
    this.imageUrls = const [],
    this.outOfStock = false,
  });

  final String id;
  final String name;
  final int price;
  final String category;
  final Color color;
  final String description;
  final List<Color> images;
  final String? imageUrl;
  final List<String> imageUrls;
  final bool outOfStock;

  List<String> get photoUrls {
    if (imageUrls.isNotEmpty) return imageUrls.take(4).toList();
    if (imageUrl != null && imageUrl!.isNotEmpty) return [imageUrl!];
    return [];
  }

  factory ProductItem.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString() ?? 'Product';
    final color = _colorFor(name);
    final urls = (json['imageUrls'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .where((url) => url.isNotEmpty)
        .toList();
    final primary = json['imageUrl']?.toString();
    return ProductItem(
      id: json['id']?.toString() ?? '',
      name: name,
      price: (json['price'] as num?)?.round() ?? 0,
      category: json['categoryName']?.toString() ?? 'General',
      color: color,
      description: json['description']?.toString() ?? '',
      images: [
        color,
        color.withValues(alpha: 0.85),
        AppColors.lavender,
        Color.alphaBlend(AppColors.primaryPurple.withValues(alpha: 0.12), color),
      ],
      imageUrl: primary,
      imageUrls: urls,
      outOfStock: json['inStock'] == false,
    );
  }

  static Color _colorFor(String seed) {
    const palette = [
      Color(0xFFF5F0E8),
      Color(0xFFFFF3E0),
      Color(0xFFE8F5E9),
      Color(0xFFF3E5F5),
      Color(0xFFE3F2FD),
      Color(0xFFFFEBEE),
    ];
    return palette[seed.hashCode.abs() % palette.length];
  }
}

class HomeProductGrid extends StatelessWidget {
  const HomeProductGrid({
    super.key,
    required this.category,
    required this.products,
    this.maxItems = 6,
  });

  final String category;
  final List<ProductItem> products;
  final int maxItems;

  List<ProductItem> get _filtered {
    final source = category == 'All Products'
        ? products
        : products.where((p) => p.category == category).toList();
    if (source.length <= maxItems) return source;
    return source.take(maxItems).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final filtered = _filtered;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
            child: child,
          ),
        );
      },
      child: filtered.isEmpty
          ? Padding(
              key: ValueKey('empty_$category'),
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  s.noProductsInCategory,
                  style: AppTheme.body(size: 14, color: AppColors.textGray),
                ),
              ),
            )
          : Column(
              key: ValueKey('${category}_${filtered.length}'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.62,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return PremiumProductCard(
                      name: product.name,
                      price: product.price,
                      category: product.category,
                      imageColor: product.color,
                      imageUrl: product.imageUrl,
                      outOfStock: product.outOfStock,
                      onTap: () => showProductDetailsSheet(context, product),
                    );
                  },
                ),
                if (products.length > maxItems ||
                    (category != 'All Products' &&
                        products.where((p) => p.category == category).length >
                            maxItems)) ...[
                  const SizedBox(height: 10),
                  Text(
                    s.showingRecentProducts(maxItems),
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      size: 12,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
