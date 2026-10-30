import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/mock/home_mock_data.dart';
import '../../../core/motion/pressable_scale.dart';
import '../../../core/recent/recent_view_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../home/product_details_screen.dart';
import '../../home/widgets/home_shop_carousel.dart';

class RecentlyViewedSection extends StatelessWidget {
  const RecentlyViewedSection({super.key});

  @override
  Widget build(BuildContext context) {
    final store = RecentViewStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (store.isEmpty) return const SizedBox.shrink();

        final items = store.items;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HomeSectionHeader(
              title: context.s.recentlyViewed,
              subtitle: context.s.recentlyViewedSubtitle,
              actionLabel: context.s.clear,
              onActionTap: store.clear,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 198,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final product = items[index];
                  return _RecentProductCard(
                    product: product,
                    catalog: items,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RecentProductCard extends StatelessWidget {
  const _RecentProductCard({
    required this.product,
    required this.catalog,
  });

  final HomeProduct product;
  final List<HomeProduct> catalog;

  @override
  Widget build(BuildContext context) {
    final image =
        product.galleryUrls.isNotEmpty ? product.galleryUrls.first : null;

    return PressableScale(
      onTap: () {
        ProductDetailsScreen.open(
          context,
          product: product,
          catalog: catalog,
        );
      },
      child: Container(
        width: 132,
        decoration: AppSurfaces.productCard(),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 5, 5, 0),
              child: AspectRatio(
                aspectRatio: 1,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ColoredBox(
                    color: product.imageColor,
                    child: image != null
                        ? AppNetworkImage(
                            url: image,
                            cacheWidth: 300,
                            cacheHeight: 300,
                            fit: BoxFit.cover,
                            errorWidget: Icon(
                              Icons.shopping_bag_outlined,
                              color: AppColors.primaryPurple
                                  .withValues(alpha: 0.4),
                            ),
                          )
                        : Icon(
                            Icons.shopping_bag_outlined,
                            color: AppColors.primaryPurple
                                .withValues(alpha: 0.4),
                          ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          size: 11.5,
                          color: AppColors.textDark,
                          weight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                    ),
                    AppTheme.numberText(
                      '₹${product.price}',
                      size: 12.5,
                      color: AppColors.primaryPurple,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
}
