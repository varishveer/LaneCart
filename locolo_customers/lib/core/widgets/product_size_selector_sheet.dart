import 'package:flutter/material.dart';

import '../mock/home_mock_data.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_network_image.dart';
import 'app_surfaces.dart';
import 'premium_button.dart';

class ProductSizeSelectorSheet extends StatefulWidget {
  const ProductSizeSelectorSheet({
    super.key,
    required this.product,
    this.initialSize,
    this.actionLabel = 'Add to Cart',
  });

  final HomeProduct product;
  final String? initialSize;
  final String actionLabel;

  static Future<String?> show(
    BuildContext context, {
    required HomeProduct product,
    String? initialSize,
    String actionLabel = 'Add to Cart',
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProductSizeSelectorSheet(
        product: product,
        initialSize: initialSize,
        actionLabel: actionLabel,
      ),
    );
  }

  @override
  State<ProductSizeSelectorSheet> createState() =>
      _ProductSizeSelectorSheetState();
}

class _ProductSizeSelectorSheetState
    extends State<ProductSizeSelectorSheet> {
  String? _selectedSize;

  HomeProduct get product => widget.product;

  @override
  void initState() {
    super.initState();
    final sizes = product.effectiveAvailableSizes;
    if (widget.initialSize != null && sizes.contains(widget.initialSize)) {
      _selectedSize = widget.initialSize;
    } else if (sizes.isNotEmpty) {
      _selectedSize = sizes.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sizes = product.effectiveAvailableSizes;
    final image =
        product.galleryUrls.isNotEmpty ? product.galleryUrls.first : null;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderGray,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 60,
                  height: 60,
                  color: product.imageColor,
                  child: image != null
                      ? AppNetworkImage(
                          url: image,
                          cacheWidth: 200,
                          cacheHeight: 200,
                          fit: BoxFit.cover,
                        )
                      : Icon(
                          Icons.shopping_bag_outlined,
                          color: AppColors.primaryPurple.withValues(alpha: 0.4),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 15,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      product.shopName,
                      style: AppTheme.body(
                        size: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AppTheme.numberText(
                      '₹${product.price}',
                      size: 16,
                      color: AppColors.primaryPurple,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(
                Icons.straighten_rounded,
                size: 18,
                color: AppColors.primaryPurple,
              ),
              const SizedBox(width: 6),
              Text(
                'Select Size',
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (sizes.isEmpty)
            Text(
              'No specific size required for this product.',
              style: AppTheme.body(size: 13, color: AppColors.textGray),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: sizes.map((sz) {
                final isSelected = _selectedSize == sz;
                final qty = product.sizeQuantities[sz];
                final isLowStock = qty != null && qty > 0 && qty <= 5;
                final isOutOfStock = qty != null && qty == 0;

                return GestureDetector(
                  onTap: isOutOfStock
                      ? null
                      : () => setState(() => _selectedSize = sz),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isOutOfStock
                          ? AppColors.borderGray.withValues(alpha: 0.2)
                          : isSelected
                              ? AppColors.primaryPurple
                              : AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isOutOfStock
                            ? AppColors.borderGray
                            : isSelected
                                ? AppColors.primaryPurple
                                : AppColors.borderGray,
                        width: isSelected ? 1.8 : 1.0,
                      ),
                      boxShadow: isSelected
                          ? AppSurfaces.softLiftRoundTinted(
                              AppColors.primaryPurple,
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          sz,
                          style: AppTheme.body(
                            size: 13.5,
                            color: isOutOfStock
                                ? AppColors.textGray
                                : isSelected
                                    ? AppColors.white
                                    : AppColors.textDark,
                            weight: FontWeight.w700,
                          ),
                        ),
                        if (isLowStock)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Only $qty left!',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? const Color(0xFFFFD700)
                                    : const Color(0xFFE65100),
                              ),
                            ),
                          )
                        else if (isOutOfStock)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'Sold Out',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textGray,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 24),
          PremiumButton(
            label: _selectedSize != null
                ? '${widget.actionLabel} (Size: $_selectedSize)'
                : widget.actionLabel,
            onPressed: (sizes.isNotEmpty && _selectedSize == null)
                ? null
                : () => Navigator.of(context).pop(_selectedSize),
          ),
        ],
      ),
    );
  }
}
