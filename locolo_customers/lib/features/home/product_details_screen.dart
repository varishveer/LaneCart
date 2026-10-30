import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/brand/app_brand.dart';
import '../../../core/auth/sign_in_required_dialog.dart';
import '../../../core/cart/cart_navigation.dart';
import '../../../core/cart/cart_store.dart';
import '../../../core/config/app_categories.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/mock/home_mock_data.dart';
import '../../../core/motion/fade_slide_page_route.dart';
import '../../../core/motion/pressable_scale.dart';
import '../../../core/price_request/price_request_service.dart';
import '../../../core/product/product_link.dart';
import '../../../core/recent/recent_view_store.dart';
import '../../../core/review/review_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_network_image.dart';
import '../../../core/widgets/product_size_selector_sheet.dart';
import '../../../core/widgets/app_page_background.dart';
import '../../../core/widgets/app_surfaces.dart';
import '../../../core/widgets/cart_icon_button.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/product_heart_button.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.catalog,
  });

  final HomeProduct product;
  final List<HomeProduct> catalog;

  static Future<void> open(
    BuildContext context, {
    required HomeProduct product,
    required List<HomeProduct> catalog,
  }) {
    unawaited(RecentViewStore.instance.add(product));
    return Navigator.of(context).push(
      FadeSlidePageRoute<void>(
        page: ProductDetailsScreen(product: product, catalog: catalog),
      ),
    );
  }

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late int _offerPrice;
  late int _minPrice;
  late int _maxPrice;
  late int _listedPrice;
  String? _selectedSize;
  bool _sendingRequest = false;
  bool _bidStoreReady = false;

  HomeProduct get product => widget.product;
  List<HomeProduct> get catalog => widget.catalog;

  /// Direct order for any price above vendor minimum; request only at exact min.
  bool get _isInstantCheckout => isInstantCheckoutOffer(
        offerPrice: _offerPrice,
        minPrice: _minPrice,
        listedPrice: _listedPrice,
      );

  @override
  void initState() {
    super.initState();
    PriceRequestStore.instance.addListener(_onBidStoreChanged);
    final existing =
        PriceRequestStore.instance.latestForProduct(product.identity);
    _listedPrice = existing?.listedPrice ?? product.price;
    final bounds = bargainBoundsFor(
      _listedPrice,
      minPrice: product.minPrice,
      maxPrice: product.maxPrice,
    );
    _minPrice = bounds.min;
    _maxPrice = bounds.max;
    _listedPrice = bounds.listed;
    _offerPrice = (existing?.hasActiveApprovedPrice == true
            ? existing!.activeApprovedPrice
            : existing?.isPending == true || existing?.isRejected == true
                ? existing!.requestedPrice
                : bounds.listed)
        .clamp(_minPrice, _maxPrice);

    _selectedSize = null;
    // ignore: unawaited_futures
    _hydrateListedFromStore();
  }

  @override
  void dispose() {
    PriceRequestStore.instance.removeListener(_onBidStoreChanged);
    super.dispose();
  }

  void _onBidStoreChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _hydrateListedFromStore() async {
    await PriceRequestStore.instance.init();
    await PriceRequestStore.instance.refresh(silent: true);
    if (!mounted) return;
    final existing =
        PriceRequestStore.instance.latestForProduct(product.identity);
    if (existing == null) return;
    final bounds = bargainBoundsFor(
      existing.listedPrice,
      minPrice: product.minPrice,
      maxPrice: product.maxPrice,
    );
    setState(() {
      _listedPrice = bounds.listed;
      _minPrice = bounds.min;
      _maxPrice = bounds.max;
      if (existing.hasActiveApprovedPrice) {
        _offerPrice = existing.activeApprovedPrice;
      } else if (existing.isPending || existing.isRejected) {
        _offerPrice = existing.requestedPrice.clamp(_minPrice, _maxPrice);
      }
    });
  }

  Future<void> _shareProduct() async {
    final s = context.s;
    final productId = product.id?.trim() ?? '';
    if (productId.isEmpty) {
      _showSnack(s.productLinkUnavailable);
      return;
    }

    final message = ProductLink.shareMessage(
      productName: product.name,
      productId: productId,
    );

    try {
      await Share.share(message);
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: message));
      if (!mounted) return;
      _showSnack(s.productLinkCopied);
    }
  }

  Future<void> _onPrimaryAction() async {
    final s = context.s;
    if (!product.isPurchasable) {
      _showSnack(s.productOutOfStock(product.name));
      return;
    }
    if (!product.canAddToCart) return;
    if (!await ensureSignedIn(context)) return;

    final bidStore = PriceRequestStore.instance;
    if (!_bidStoreReady) {
      await bidStore.init();
      _bidStoreReady = true;
    }

    if (product.hasSizes && _selectedSize == null) {
      final chosen = await ProductSizeSelectorSheet.show(
        context,
        product: product,
      );
      if (chosen == null) return;
      setState(() => _selectedSize = chosen);
    }

    final targetProduct = _selectedSize != null
        ? product.copyWith(selectedSize: _selectedSize)
        : product;

    if (_isInstantCheckout) {
      if (bidStore.isLockedToListed(product.identity) &&
          _offerPrice != _listedPrice) {
        _showSnack(s.priceBidMaxMessage);
        return;
      }
      await CartStore.instance.add(
        targetProduct.copyWith(price: _offerPrice),
      );
      if (!mounted) return;
      if (_offerPrice != _listedPrice) {
        _showSnack(s.aboveAvgAddedToCart);
      }
      await CartNavigation.openAfterAdd(context);
      return;
    }

    // Approved offer still valid 24h — add at approved price, no new bid.
    final approved = bidStore.approvedPriceFor(product.identity);
    if (approved != null) {
      await CartStore.instance.upsertProduct(
        targetProduct.copyWith(price: approved, badge: 'Approved offer'),
      );
      if (!mounted) return;
      _showSnack(s.approvedOfferApplied);
      await CartNavigation.openAfterAdd(context);
      return;
    }

    if (bidStore.isLockedToListed(product.identity)) {
      _showSnack(s.priceBidMaxMessage);
      return;
    }

    final vendorId = product.vendorId?.trim() ?? '';
    if (vendorId.isEmpty) {
      _showSnack(s.priceRequestsUnavailable);
      return;
    }

    setState(() => _sendingRequest = true);
    try {
      final result = await bidStore.submit(
        product: targetProduct.copyWith(price: _listedPrice),
        requestedPrice: _offerPrice,
        listedPrice: _listedPrice,
      );
      final bidProduct = targetProduct.copyWith(
        price: result.requestedPrice,
        badge: 'Bid pending',
      );
      await CartStore.instance.upsertProduct(bidProduct);
      if (!mounted) return;
      setState(() => _sendingRequest = false);
      _showSnack(
        s.priceOfferSentAddedToCart(
          _formatPrice(result.requestedPrice),
          result.bidAttempt,
          kMaxPriceBidAttempts,
        ),
      );
      await CartNavigation.openAfterAdd(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => _sendingRequest = false);
      final message = error.toString().replaceFirst('Exception: ', '');
      _showSnack(
        message.isNotEmpty ? message : s.couldNotSendPriceRequest,
      );
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primaryPurple,
        content: Text(
          message,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final similar = HomeProduct.similarInCategory(product, catalog);
    final gallery = product.detailGallery;

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Row(
                          children: [
                            _CircleIconButton(
                              icon: Icons.arrow_back_rounded,
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            const Spacer(),
                            Text(
                              AppBrand.name,
                              style: AppTheme.headingSerif(
                                size: 18,
                                color: AppColors.primaryPurple,
                              ),
                            ),
                            const Spacer(),
                            _CircleIconButton(
                              icon: Icons.share_rounded,
                              onTap: _shareProduct,
                            ),
                            const SizedBox(width: 6),
                            const CartIconButton(size: 40),
                            const SizedBox(width: 6),
                            ProductHeartButton(product: product),
                          ],
                        ),
                      ),
                    ),
                    ContiguousGallerySlot(product: product, gallery: gallery),
                      ContiguousDetailsSlot(
                        product: product,
                        catalog: catalog,
                        similar: similar,
                        listedPrice: _listedPrice,
                        minPrice: _minPrice,
                        maxPrice: _maxPrice,
                        offerPrice: _offerPrice,
                        selectedSize: _selectedSize,
                        onSizeSelected: (sz) => setState(() => _selectedSize = sz),
                        bidLocked: PriceRequestStore.instance
                            .isLockedToListed(product.identity),
                      lockMessage: PriceRequestStore.instance
                              .latestForProduct(product.identity)
                              ?.customerMessage ??
                          context.s.priceBidMaxMessage,
                      approvedOfferActive: PriceRequestStore.instance
                          .hasActiveApprovedPrice(product.identity),
                      approvedOfferPrice: PriceRequestStore.instance
                              .approvedPriceFor(product.identity) ??
                          0,
                      approvedOfferMessage: () {
                        final req = PriceRequestStore.instance
                            .latestForProduct(product.identity);
                        if (req == null || !req.hasActiveApprovedPrice) {
                          return '';
                        }
                        final until = req.acceptedUntil;
                        if (until == null) {
                          return context.s.approvedOfferActive24h;
                        }
                        final untilText =
                            until.toLocal().toString().substring(0, 16);
                        return context.s.approvedOfferActiveUntil(untilText);
                      }(),
                      onOfferChanged: (value) {
                        setState(() => _offerPrice = value);
                      },
                    ),
                  ],
                ),
              ),
              _BottomActions(
                product: product,
                isListedPrice: _isInstantCheckout ||
                    PriceRequestStore.instance
                        .hasActiveApprovedPrice(product.identity),
                isLoading: _sendingRequest,
                offerPrice: PriceRequestStore.instance
                        .approvedPriceFor(product.identity) ??
                    _offerPrice,
                onPressed: _onPrimaryAction,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ContiguousGallerySlot extends StatelessWidget {
  const ContiguousGallerySlot({
    super.key,
    required this.product,
    required this.gallery,
  });

  final HomeProduct product;
  final List<String> gallery;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: _ProductGallery(product: product, gallery: gallery),
      ),
    );
  }
}

class ContiguousDetailsSlot extends StatelessWidget {
  const ContiguousDetailsSlot({
    super.key,
    required this.product,
    required this.catalog,
    required this.similar,
    required this.listedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.offerPrice,
    required this.onOfferChanged,
    this.selectedSize,
    this.onSizeSelected,
    this.bidLocked = false,
    this.lockMessage = '',
    this.approvedOfferActive = false,
    this.approvedOfferPrice = 0,
    this.approvedOfferMessage = '',
  });

  final HomeProduct product;
  final List<HomeProduct> catalog;
  final List<HomeProduct> similar;
  final int listedPrice;
  final int minPrice;
  final int maxPrice;
  final int offerPrice;
  final ValueChanged<int> onOfferChanged;
  final String? selectedSize;
  final ValueChanged<String>? onSizeSelected;
  final bool bidLocked;
  final String lockMessage;
  final bool approvedOfferActive;
  final int approvedOfferPrice;
  final String approvedOfferMessage;

  @override
  Widget build(BuildContext context) {
    return ContiguousDetailsSlot2(
      product: product,
      catalog: catalog,
      similar: similar,
      listedPrice: listedPrice,
      minPrice: minPrice,
      maxPrice: maxPrice,
      offerPrice: offerPrice,
      selectedSize: selectedSize,
      onSizeSelected: onSizeSelected,
      bidLocked: bidLocked,
      lockMessage: lockMessage,
      approvedOfferActive: approvedOfferActive,
      approvedOfferPrice: approvedOfferPrice,
      approvedOfferMessage: approvedOfferMessage,
      onOfferChanged: onOfferChanged,
    );
  }
}

class ContiguousDetailsSlot2 extends StatelessWidget {
  const ContiguousDetailsSlot2({
    super.key,
    required this.product,
    required this.catalog,
    required this.similar,
    required this.listedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.offerPrice,
    required this.onOfferChanged,
    this.selectedSize,
    this.onSizeSelected,
    this.bidLocked = false,
    this.lockMessage = '',
    this.approvedOfferActive = false,
    this.approvedOfferPrice = 0,
    this.approvedOfferMessage = '',
  });

  final HomeProduct product;
  final List<HomeProduct> catalog;
  final List<HomeProduct> similar;
  final int listedPrice;
  final int minPrice;
  final int maxPrice;
  final int offerPrice;
  final ValueChanged<int> onOfferChanged;
  final String? selectedSize;
  final ValueChanged<String>? onSizeSelected;
  final bool bidLocked;
  final String lockMessage;
  final bool approvedOfferActive;
  final int approvedOfferPrice;
  final String approvedOfferMessage;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (product.badge != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  context.s.productBadgeLabel(product.badge!).toUpperCase(),
                  style: AppTheme.body(
                    size: 10,
                    color: AppColors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              product.name,
              style: AppTheme.headingSerif(
                size: 26,
                color: AppColors.primaryPurple,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                AppTheme.numberText(
                  '₹${_formatPrice(listedPrice)}',
                  size: 22,
                  color: AppColors.primaryPurple,
                ),
                const SizedBox(width: 10),
                _StockChip(product: product),
              ],
            ),
            if (onSizeSelected != null)
              _SizeSelectionSection(
                product: product,
                selectedSize: selectedSize,
                onSizeSelected: onSizeSelected!,
              ),
            if (approvedOfferActive) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFA5D6A7)),
                ),
                child: Text(
                  approvedOfferMessage.isNotEmpty
                      ? approvedOfferMessage
                      : s.approvedOfferActive24h,
                  style: AppTheme.body(size: 12, height: 1.35),
                ),
              ),
            ] else if (bidLocked) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFCDD2)),
                ),
                child: Text(
                  lockMessage.isNotEmpty
                      ? lockMessage
                      : s.priceBidMaxMessage,
                  style: AppTheme.body(size: 12, height: 1.35),
                ),
              ),
            ] else if (listedPrice > 0 && minPrice < maxPrice) ...[
              const SizedBox(height: 18),
              _PriceOfferSlider(
                listedPrice: listedPrice,
                minPrice: minPrice,
                maxPrice: maxPrice,
                offerPrice: offerPrice,
                onChanged: onOfferChanged,
              ),
            ],
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.category_outlined,
              label: s.category,
              value: product.displayCategory,
            ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: s.market,
              value: product.market,
            ),
            const SizedBox(height: 18),
            Text(
              s.aboutThisProduct,
              style: AppTheme.body(
                size: 15,
                color: AppColors.textDark,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              product.description.trim().isNotEmpty
                  ? product.description.trim()
                  : s.defaultProductDescription,
              style: AppTheme.body(size: 13.5, height: 1.45),
            ),
            if (product.details.trim().isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                s.productDetails,
                style: AppTheme.body(
                  size: 15,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              _DetailsBlock(details: product.details.trim()),
            ],
            const SizedBox(height: 18),
            _ReturnExchangePolicyCard(),
            const SizedBox(height: 24),
            _ProductReviewsSection(product: product),
            if (similar.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text(
                s.similarInCategory(product.category),
                style: AppTheme.headingSerif(
                  size: 20,
                  color: AppColors.primaryPurple,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.moreFromSameCategory,
                style: AppTheme.body(size: 12),
              ),
              const SizedBox(height: 12),
              _SimilarProductsRow(products: similar, catalog: catalog),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

String _formatPrice(int price) {
  final str = price.toString();
  if (str.length <= 3) return str;
  return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
}

class _ProductGallery extends StatefulWidget {
  const _ProductGallery({
    required this.product,
    required this.gallery,
  });

  final HomeProduct product;
  final List<String> gallery;

  @override
  State<_ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<_ProductGallery> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final gallery = widget.gallery;
    final count = gallery.length.clamp(0, 4);
    final photos = gallery.take(4).toList();

    return Column(
      children: [
        Hero(
          tag: 'product-image-${product.identity}',
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 4 / 5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        product.imageColor,
                        AppColors.lavender.withValues(alpha: 0.7),
                      ],
                    ),
                  ),
                  child: photos.isEmpty
                      ? Center(
                          child: Icon(
                            AppCategories.iconFor(product.category),
                            size: 72,
                            color: AppColors.primaryPurple
                                .withValues(alpha: 0.45),
                          ),
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            PageView.builder(
                              itemCount: count,
                              onPageChanged: (value) {
                                setState(() => _index = value);
                              },
                              itemBuilder: (context, index) {
                                return AppNetworkImage(
                                  url: photos[index],
                                  cacheWidth: 800,
                                  cacheHeight: 800,
                                  fit: BoxFit.cover,
                                  errorWidget: Center(
                                    child: Icon(
                                      AppCategories.iconFor(product.category),
                                      size: 72,
                                      color: AppColors.primaryPurple
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (count > 1)
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${_index + 1}/$count',
                                    style: AppTheme.body(
                                      size: 11,
                                      color: AppColors.white,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            Positioned(
                              left: 12,
                              bottom: 12,
                              child: Container(
                                constraints:
                                    const BoxConstraints(maxWidth: 160),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.42),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  product.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    size: 11,
                                    color: AppColors.white,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(count, (i) {
              final active = i == _index;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.primaryPurple
                      : AppColors.primaryPurple.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({required this.product});

  final HomeProduct product;

  @override
  Widget build(BuildContext context) {
    final inStock = product.isPurchasable;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: inStock
            ? AppColors.mint.withValues(alpha: 0.14)
            : AppColors.borderGray.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        inStock
            ? (product.stockLeft != null
                ? context.s.stockLeftCount(product.stockLeft!)
                : context.s.inStock)
            : context.s.outOfStock,
        style: AppTheme.body(
          size: 11.5,
          color: inStock ? AppColors.mint : AppColors.textGray,
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.neonPurple),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: AppTheme.body(
            size: 13,
            color: AppColors.textGray,
            weight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTheme.body(
              size: 13,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReturnExchangePolicyCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavender.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_return_outlined,
                size: 18,
                color: AppColors.primaryPurple,
              ),
              const SizedBox(width: 8),
              Text(
                s.returnExchangePolicyTitle,
                style: AppTheme.body(
                  size: 14,
                  weight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.returnExchangePolicyBody,
            style: AppTheme.body(
              size: 12.5,
              height: 1.4,
              color: AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsBlock extends StatelessWidget {
  const _DetailsBlock({required this.details});

  final String details;

  @override
  Widget build(BuildContext context) {
    final lines = details
        .split(RegExp(r'[\n;|]'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: const BoxDecoration(
                    color: AppColors.neonPurple,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    lines[i],
                    style: AppTheme.body(size: 13, height: 1.4),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SimilarProductsRow extends StatelessWidget {
  const _SimilarProductsRow({
    required this.products,
    required this.catalog,
  });

  final List<HomeProduct> products;
  final List<HomeProduct> catalog;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 196,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = products[index];
          return _SimilarProductCard(
            product: item,
            onTap: () {
              unawaited(RecentViewStore.instance.add(item));
              Navigator.of(context).pushReplacement(
                FadeSlidePageRoute<void>(
                  page: ProductDetailsScreen(
                    product: item,
                    catalog: catalog,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SimilarProductCard extends StatelessWidget {
  const _SimilarProductCard({
    required this.product,
    required this.onTap,
  });

  final HomeProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = product.galleryUrls.isNotEmpty
        ? product.galleryUrls.first
        : null;

    return PressableScale(
      onTap: onTap,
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
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: product.imageColor,
                        child: image != null
                            ? AppNetworkImage(
                                url: image,
                                cacheWidth: 300,
                                cacheHeight: 300,
                                fit: BoxFit.cover,
                                errorWidget: Center(
                                  child: Icon(
                                    Icons.shopping_bag_outlined,
                                    color: AppColors.primaryPurple
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                              )
                            : Center(
                                child: Icon(
                                  Icons.shopping_bag_outlined,
                                  color: AppColors.primaryPurple
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: ProductHeartButton(
                          product: product,
                          size: 28,
                          iconSize: 14,
                          frosted: true,
                        ),
                      ),
                    ],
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
                    const SizedBox(height: 2),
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

class _ProductReviewsSection extends StatefulWidget {
  const _ProductReviewsSection({required this.product});

  final HomeProduct product;

  @override
  State<_ProductReviewsSection> createState() => _ProductReviewsSectionState();
}

class _ProductReviewsSectionState extends State<_ProductReviewsSection> {
  ProductReviewSummary? _summary;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final productId = widget.product.id ?? '';
    if (productId.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final res = await ReviewService.instance.fetchProductReviews(productId);
    if (!mounted) return;
    setState(() {
      _summary = res;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final reviews = summary?.reviews ?? [];
    final avgRating = summary?.averageRating ?? 5.0;
    final count = summary?.reviewCount ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Customer Reviews & Ratings',
              style: AppTheme.headingSerif(
                size: 20,
                color: AppColors.primaryPurple,
              ),
            ),
            if (count > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lavender,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, size: 16, color: AppColors.yellow),
                    const SizedBox(width: 4),
                    Text(
                      '$avgRating ($count)',
                      style: AppTheme.body(
                        size: 12,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (reviews.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: AppSurfaces.card(borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.rate_review_outlined, color: AppColors.primaryPurple, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'No reviews yet',
                      style: AppTheme.body(size: 14, weight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Purchased this product? Go to your My Orders page to submit a rating & review!',
                  style: AppTheme.body(size: 12.5, color: AppColors.textGray),
                ),
              ],
            ),
          )
        else
          Column(
            children: [
              for (final rev in reviews) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: AppSurfaces.card(borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              rev.customerName,
                              style: AppTheme.body(
                                size: 13.5,
                                color: AppColors.textDark,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.verified_user_rounded, size: 12, color: Color(0xFF2E7D32)),
                                SizedBox(width: 4),
                                Text(
                                  'Verified Buyer',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2E7D32),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (int i = 1; i <= 5; i++)
                            Icon(
                              i <= rev.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                              size: 16,
                              color: i <= rev.rating ? AppColors.yellow : AppColors.borderGray,
                            ),
                          const SizedBox(width: 8),
                          if (rev.createdAt != null)
                            Text(
                              '${rev.createdAt!.day}/${rev.createdAt!.month}/${rev.createdAt!.year}',
                              style: AppTheme.body(size: 11, color: AppColors.textGray),
                            ),
                        ],
                      ),
                      if (rev.comment.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          rev.comment,
                          style: AppTheme.body(size: 13, height: 1.4),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
      ],
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.product,
    required this.isListedPrice,
    required this.isLoading,
    required this.offerPrice,
    required this.onPressed,
  });

  final HomeProduct product;
  final bool isListedPrice;
  final bool isLoading;
  final int offerPrice;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final label = !product.isPurchasable
        ? s.outOfStock
        : isListedPrice
            ? s.addToCart
            : s.requestPriceAndAdd;
    final icon = isListedPrice
        ? Icons.shopping_bag_outlined
        : Icons.handshake_outlined;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(
            color: AppColors.primaryPurple.withValues(alpha: 0.06),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (product.canAddToCart && !isListedPrice)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  s.bidChancesWarning,
                  textAlign: TextAlign.center,
                  style: AppTheme.body(size: 11.5, height: 1.35),
                ),
              ),
            PremiumButton(
              label: label,
              expanded: true,
              showArrow: false,
              icon: icon,
              isLoading: isLoading,
              onPressed: product.canAddToCart && !isLoading ? onPressed : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferMood {
  const _OfferMood({
    required this.emoji,
    required this.text,
    required this.tint,
  });

  final String emoji;
  final String text;
  final Color tint;
}

_OfferMood _moodForOffer({
  required BuildContext context,
  required int offerPrice,
  required int minPrice,
  required int listedPrice,
  required int maxPrice,
}) {
  final s = context.s;
  if (offerPrice == listedPrice) {
    return _OfferMood(
      emoji: '😊',
      text: s.buyNow,
      tint: const Color(0xFF2E7D32),
    );
  }

  if (offerPrice < listedPrice) {
    // Exact vendor minimum → request; anything higher → direct order.
    if (offerPrice <= minPrice) {
      return _OfferMood(
        emoji: '😢',
        text: s.offerMoodVeryLow,
        tint: const Color(0xFFC62828),
      );
    }
    final span = (listedPrice - minPrice).clamp(1, 10000000);
    final t = ((offerPrice - minPrice) / span).clamp(0.0, 1.0);
    if (t <= 0.45) {
      return _OfferMood(
        emoji: '🙂',
        text: s.offerMoodLow,
        tint: const Color(0xFF558B2F),
      );
    }
    if (t <= 0.75) {
      return _OfferMood(
        emoji: '😊',
        text: s.offerMoodModerate,
        tint: const Color(0xFF2E7D32),
      );
    }
    return _OfferMood(
      emoji: '😄',
      text: s.offerMoodCloseToListed,
      tint: const Color(0xFF00897B),
    );
  }

  final span = (maxPrice - listedPrice).clamp(1, 10000000);
  final t = ((offerPrice - listedPrice) / span).clamp(0.0, 1.0);
  if (t <= 0.25) {
    return _OfferMood(
      emoji: '😄',
      text: s.offerMoodAboveAvgLow,
      tint: const Color(0xFF00897B),
    );
  }
  if (t <= 0.55) {
    return _OfferMood(
      emoji: '😁',
      text: s.offerMoodAboveAvgMid,
      tint: const Color(0xFF1565C0),
    );
  }
  if (t <= 0.8) {
    return _OfferMood(
      emoji: '🤩',
      text: s.offerMoodAboveAvgHigh,
      tint: const Color(0xFF6A1B9A),
    );
  }
  return _OfferMood(
    emoji: '🥳',
    text: s.offerMoodTopOffer,
    tint: const Color(0xFFAD1457),
  );
}

class _PriceOfferSlider extends StatelessWidget {
  const _PriceOfferSlider({
    required this.listedPrice,
    required this.minPrice,
    required this.maxPrice,
    required this.offerPrice,
    required this.onChanged,
  });

  final int listedPrice;
  final int minPrice;
  final int maxPrice;
  final int offerPrice;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final isListed = offerPrice == listedPrice;
    final mood = _moodForOffer(
      context: context,
      offerPrice: offerPrice,
      minPrice: minPrice,
      listedPrice: listedPrice,
      maxPrice: maxPrice,
    );
    final sliderValue = offerPriceToSlider(
      offerPrice: offerPrice,
      minPrice: minPrice,
      listedPrice: listedPrice,
      maxPrice: maxPrice,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            mood.tint.withValues(alpha: 0.08),
            const Color(0xFFE8F4FF),
            const Color(0xFFF5FBFF),
          ],
        ),
        border: Border.all(color: mood.tint.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                s.yourOffer,
                style: AppTheme.body(
                  size: 13,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                isInstantCheckoutOffer(
                      offerPrice: offerPrice,
                      minPrice: minPrice,
                      listedPrice: listedPrice,
                    )
                    ? s.instantCheckout
                    : s.sendsARequest,
                style: AppTheme.body(size: 11, color: mood.tint),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: mood.tint.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, animation) {
                    return ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: Text(
                    mood.emoji,
                    key: ValueKey(mood.emoji),
                    style: const TextStyle(fontSize: 28),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Text(
                      mood.text,
                      key: ValueKey(mood.text),
                      style: AppTheme.body(
                        size: 13.5,
                        color: mood.tint,
                        weight: FontWeight.w800,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppTheme.numberText(
                '₹${_formatPrice(offerPrice)}',
                size: 28,
                color: AppColors.primaryPurple,
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  isListed
                      ? s.markerListed
                      : offerPrice < listedPrice
                          ? s.markerBelowAvg
                          : s.markerAboveAvg,
                  style: AppTheme.body(size: 11.5, color: mood.tint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: mood.tint,
              inactiveTrackColor: AppColors.borderGray,
              thumbColor: mood.tint,
              overlayColor: mood.tint.withValues(alpha: 0.14),
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
            ),
            child: Slider(
              value: sliderValue.clamp(0.0, 1.0),
              min: 0,
              max: 1,
              divisions: 100,
              label: '₹$offerPrice',
              onChanged: (value) {
                onChanged(
                  sliderToOfferPrice(
                    slider: value,
                    minPrice: minPrice,
                    listedPrice: listedPrice,
                    maxPrice: maxPrice,
                  ),
                );
              },
            ),
          ),
          SizedBox(
            height: 28,
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${s.minPriceLabel} ₹${_formatPrice(minPrice)}',
                    style: AppTheme.body(size: 10.5),
                  ),
                ),
                Align(
                  alignment: Alignment.center,
                  child: Text(
                    '${s.avgPriceLabel} ₹${_formatPrice(listedPrice)}',
                    style: AppTheme.body(
                      size: 10.5,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${s.maxPriceLabel} ₹${_formatPrice(maxPrice)}',
                    style: AppTheme.body(size: 10.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: const CircleBorder(),
      elevation: 2.5,
      shadowColor: AppColors.primaryPurple.withValues(alpha: 0.28),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: AppColors.primaryPurple, size: 22),
        ),
      ),
    );
  }
}

class _SizeSelectionSection extends StatelessWidget {
  const _SizeSelectionSection({
    required this.product,
    required this.selectedSize,
    required this.onSizeSelected,
  });

  final HomeProduct product;
  final String? selectedSize;
  final ValueChanged<String> onSizeSelected;

  @override
  Widget build(BuildContext context) {
    final sizes = product.availableSizes.isNotEmpty
        ? product.availableSizes
        : product.sizeQuantities.keys.toList();
    if (sizes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.straighten_rounded, size: 18, color: AppColors.primaryPurple),
            const SizedBox(width: 6),
            Text(
              'Select Available Size',
              style: AppTheme.body(
                size: 14,
                color: AppColors.textDark,
                weight: FontWeight.w700,
              ),
            ),
            if (selectedSize != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Selected: $selectedSize',
                  style: AppTheme.body(
                    size: 11,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: sizes.map((sz) {
            final isSelected = selectedSize == sz;
            final qty = product.sizeQuantities[sz];
            final isLowStock = qty != null && qty > 0 && qty <= 5;
            final isOutOfStock = qty != null && qty == 0;

            return GestureDetector(
              onTap: isOutOfStock ? null : () => onSizeSelected(sz),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isOutOfStock
                      ? AppColors.borderGray.withValues(alpha: 0.3)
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
                      ? [
                          BoxShadow(
                            color: AppColors.primaryPurple.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : const [],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          sz,
                          style: AppTheme.body(
                            size: 13,
                            color: isOutOfStock
                                ? AppColors.textGray
                                : isSelected
                                    ? AppColors.white
                                    : AppColors.textDark,
                            weight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: AppColors.white,
                          ),
                        ],
                      ],
                    ),
                    if (isLowStock) ...[
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.yellow
                              : const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.yellow
                                : const Color(0xFFFFB74D),
                          ),
                        ),
                        child: Text(
                          'Only $qty left!',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: isSelected
                                ? AppColors.textDark
                                : const Color(0xFFE65100),
                          ),
                        ),
                      ),
                    ] else if (isOutOfStock) ...[
                      const SizedBox(height: 2),
                      const Text(
                        'Out of stock',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
