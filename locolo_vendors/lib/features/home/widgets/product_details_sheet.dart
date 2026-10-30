import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';
import 'home_product_grid.dart';

Future<void> showProductDetailsSheet(
  BuildContext context,
  ProductItem product,
) {
  return showPremiumSheet<void>(
    context: context,
    builder: (context) => _ProductDetailsSheet(product: product),
  );
}

class _ProductDetailsSheet extends StatefulWidget {
  const _ProductDetailsSheet({required this.product});

  final ProductItem product;

  @override
  State<_ProductDetailsSheet> createState() => _ProductDetailsSheetState();
}

class _ProductDetailsSheetState extends State<_ProductDetailsSheet> {
  late final PageController _pageController;
  int _currentImage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final media = MediaQuery.of(context);
    final sheetHeight = media.size.height * (2 / 3);
    final bottomInset = media.viewPadding.bottom;
    final product = widget.product;
    final photoUrls = product.photoUrls;
    final fallbackImages = product.images.take(4).toList();
    final slideCount =
        photoUrls.isNotEmpty ? photoUrls.length : fallbackImages.length;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: sheetHeight,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.white, AppColors.lavender],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Color(0x332E005C),
              blurRadius: 28,
              offset: Offset(0, -8),
            ),
          ],
        ),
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
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + bottomInset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: sheetHeight * 0.28,
                      child: Stack(
                        children: [
                          PageView.builder(
                            controller: _pageController,
                            itemCount: slideCount,
                            onPageChanged: (index) {
                              setState(() => _currentImage = index);
                            },
                            itemBuilder: (context, index) {
                              if (photoUrls.isNotEmpty) {
                                return Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.primaryPurple
                                          .withValues(alpha: 0.08),
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Image.network(
                                    photoUrls[index],
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: AppColors.lavender,
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.broken_image_outlined,
                                        color: AppColors.primaryPurple,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              final image = fallbackImages[index];
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      image,
                                      AppColors.white.withValues(alpha: 0.88),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: AppColors.primaryPurple
                                        .withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    _categoryIcon(product.category),
                                    size: 42,
                                    color: AppColors.primaryPurple
                                        .withValues(alpha: 0.78),
                                  ),
                                ),
                              );
                            },
                          ),
                          if (product.outOfStock)
                            Positioned(
                              top: 12,
                              left: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE53935),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  s.outOfStockBadge,
                                  style: AppTheme.body(
                                    size: 9,
                                    color: AppColors.white,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        slideCount,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _currentImage == index ? 18 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _currentImage == index
                                ? AppColors.primaryPurple
                                : AppColors.borderGray,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryPurple.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        context.s
                            .catalogOptionLabel(product.category)
                            .toUpperCase(),
                        style: AppTheme.body(
                          size: 10,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 17,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.description,
                              style: AppTheme.body(size: 12.5, height: 1.45),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _InfoChip(
                                  icon: Icons.inventory_2_outlined,
                                  label: product.outOfStock
                                      ? s.outOfStock
                                      : s.inStock,
                                  color: product.outOfStock
                                      ? const Color(0xFFE53935)
                                      : const Color(0xFF2E9E5A),
                                ),
                                const SizedBox(width: 8),
                                _InfoChip(
                                  icon: Icons.star_rounded,
                                  label: s.featured,
                                  color: AppColors.gold,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.price,
                              style: AppTheme.body(size: 11, color: AppColors.textGray),
                            ),
                            const SizedBox(height: 2),
                            AppTheme.numberText(
                              '₹${_formatPrice(product.price)}',
                              size: 22,
                              color: AppColors.primaryPurple,
                            ),
                          ],
                        ),
                        const Spacer(),
                        PremiumButton(
                          label: s.close,
                          size: PremiumButtonSize.compact,
                          showArrow: false,
                          onPressed: () => Navigator.of(context).pop(),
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

  static IconData _categoryIcon(String category) {
    return switch (category) {
      'Kurtas' => Icons.checkroom_outlined,
      'Sarees' => Icons.woman_outlined,
      'Handicrafts' => Icons.handyman_outlined,
      _ => Icons.shopping_bag_outlined,
    };
  }

  static String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTheme.body(
              size: 11,
              color: color,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
