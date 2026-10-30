import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/mock/home_mock_data.dart';
import '../../core/motion/pressable_scale.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/wishlist/wishlist_store.dart';
import '../home/product_details_screen.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final store = WishlistStore.instance;

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                child: Row(
                  children: [
                    Material(
                      color: AppColors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primaryPurple,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.wishlist,
                        style: AppTheme.headingSerif(
                          size: 24,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: store,
                      builder: (context, _) {
                        return Text(
                          context.s.wishlistSavedCount(store.count),
                          style: AppTheme.body(
                            size: 12,
                            color: AppColors.textGray,
                            weight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: store,
                  builder: (context, _) {
                    if (store.isEmpty) {
                      return const _EmptyWishlist();
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: store.items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final product = store.items[index];
                        return _WishlistTile(
                          product: product,
                          onOpen: () {
                            ProductDetailsScreen.open(
                              context,
                              product: product,
                              catalog: store.items,
                            );
                          },
                          onRemove: () => store.remove(product),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyWishlist extends StatelessWidget {
  const _EmptyWishlist();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_border_rounded,
              size: 48,
              color: AppColors.primaryPurple.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 14),
            Text(
              s.wishlistEmpty,
              style: AppTheme.body(
                size: 15,
                color: AppColors.textDark,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.wishlistEmptyHint,
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _WishlistTile extends StatelessWidget {
  const _WishlistTile({
    required this.product,
    required this.onOpen,
    required this.onRemove,
  });

  final HomeProduct product;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final image =
        product.galleryUrls.isNotEmpty ? product.galleryUrls.first : null;

    return PressableScale(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: AppSurfaces.productCard(),
        child: Row(
          children: [
            Container(
              width: 84,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: product.imageColor,
              ),
              clipBehavior: Clip.antiAlias,
              child: image != null
                  ? AppNetworkImage(
                      url: image,
                      cacheWidth: 300,
                      cacheHeight: 300,
                      fit: BoxFit.cover,
                      errorWidget: Icon(
                        Icons.shopping_bag_outlined,
                        color: AppColors.primaryPurple.withValues(alpha: 0.4),
                      ),
                    )
                  : Icon(
                      Icons.shopping_bag_outlined,
                      color: AppColors.primaryPurple.withValues(alpha: 0.4),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.category.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 9.5,
                      color: AppColors.neonPurple,
                      weight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 14,
                      color: AppColors.textDark,
                      weight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppTheme.numberText(
                    '₹${product.price}',
                    size: 16,
                    color: AppColors.primaryPurple,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            CircleIconShell(
              size: 40,
              onTap: onRemove,
              child: const Icon(
                Icons.favorite_rounded,
                color: Color(0xFFE11D48),
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
