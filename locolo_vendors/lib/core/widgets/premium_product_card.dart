import 'package:flutter/material.dart';

import '../l10n/l10n_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class PremiumProductCard extends StatefulWidget {
  const PremiumProductCard({
    super.key,
    required this.name,
    required this.price,
    required this.category,
    required this.imageColor,
    required this.onTap,
    this.imageUrl,
    this.subtitle,
    this.outOfStock = false,
    this.statusLabel,
    this.footer,
  });

  final String name;
  final int price;
  final String category;
  final Color imageColor;
  final String? imageUrl;
  final VoidCallback onTap;
  final String? subtitle;
  final bool outOfStock;
  final String? statusLabel;
  final Widget? footer;

  @override
  State<PremiumProductCard> createState() => _PremiumProductCardState();
}

class _PremiumProductCardState extends State<PremiumProductCard> {
  double _scale = 1;

  Future<void> _handleTap() async {
    setState(() => _scale = 0.97);
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (!mounted) return;
    setState(() => _scale = 1);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AnimatedScale(
      scale: _scale,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _handleTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.white, AppColors.lavender],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.primaryPurple.withValues(alpha: 0.1),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryPurple.withValues(alpha: 0.12),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: widget.footer == null ? 5 : 4,
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              widget.imageColor,
                              AppColors.white.withValues(alpha: 0.92),
                            ],
                          ),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(22),
                          ),
                          image: widget.imageUrl != null &&
                                  widget.imageUrl!.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(widget.imageUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: Stack(
                          children: [
                            if (widget.imageUrl == null ||
                                widget.imageUrl!.isEmpty) ...[
                              Positioned(
                                top: -20,
                                right: -12,
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.white.withValues(alpha: 0.2),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: -16,
                                left: -10,
                                child: Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.primaryPurple
                                        .withValues(alpha: 0.06),
                                  ),
                                ),
                              ),
                            ],
                            Positioned(
                              left: 12,
                              top: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.white.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppColors.primaryPurple
                                        .withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Text(
                                  context.s
                                      .catalogOptionLabel(widget.category)
                                      .toUpperCase(),
                                  style: AppTheme.body(
                                    size: 8.5,
                                    color: AppColors.primaryPurple,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            Center(
                              child: Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppColors.white.withValues(alpha: 0.95),
                                      AppColors.white.withValues(alpha: 0.55),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primaryPurple
                                          .withValues(alpha: 0.1),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _categoryIcon(widget.category),
                                  size: 34,
                                  color: AppColors.primaryPurple
                                      .withValues(alpha: 0.8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.outOfStock)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.42),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(22),
                              ),
                            ),
                            child: Center(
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
                                  s.outOfStockUpper,
                                  style: AppTheme.body(
                                    size: 9,
                                    color: AppColors.white,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else if (widget.statusLabel != null)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primaryPurple,
                                  AppColors.neonPurple,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              widget.statusLabel!,
                              style: AppTheme.body(
                                size: 8,
                                color: AppColors.white,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: widget.footer == null ? 4 : 5,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            size: 12,
                            color: AppColors.textDark,
                            weight: FontWeight.w700,
                            height: 1.28,
                          ),
                        ),
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            widget.subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              size: 10,
                              color: AppColors.textGray,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.primaryPurple,
                                AppColors.neonPurple,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryPurple
                                    .withValues(alpha: 0.18),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: AppTheme.numberText(
                            '₹${_formatPrice(widget.price)}',
                            size: 12,
                            color: AppColors.white,
                          ),
                        ),
                        if (widget.footer != null) ...[
                          const SizedBox(height: 8),
                          widget.footer!,
                        ] else ...[
                          const Spacer(),
                          Text(
                            widget.outOfStock
                                ? s.temporarilyUnavailable
                                : s.readyToFeature,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              size: 10,
                              color: widget.outOfStock
                                  ? const Color(0xFFE53935)
                                  : AppColors.textGray,
                              weight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static IconData _categoryIcon(String category) {
    return switch (category) {
      'Kurtas' => Icons.checkroom_outlined,
      'Sarees' => Icons.woman_outlined,
      'Handicrafts' => Icons.handyman_outlined,
      'Jewelry' => Icons.diamond_outlined,
      'Home Decor' => Icons.home_outlined,
      _ => Icons.shopping_bag_outlined,
    };
  }

  static String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }
}
