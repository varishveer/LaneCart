import 'package:flutter/material.dart';

import '../../core/auth/sign_in_required_dialog.dart';
import '../../core/cart/cart_store.dart';
import '../../core/config/app_config.dart';
import '../../core/enquiry/enquiry_cart_product.dart';
import '../../core/enquiry/enquiry_order_store.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/mock/home_mock_data.dart';
import '../../core/price_request/price_request_service.dart';
import '../../core/profile/address_store.dart';
import '../../core/profile/profile_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_validation.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/product_size_selector_sheet.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';
import '../home/product_details_screen.dart';
import '../profile/sign_in_screen.dart';
import 'cart_payment_screen.dart';
import 'checkout_address_sheet.dart';
import 'widgets/checkout_coupon_field.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({
    super.key,
    this.asTab = false,
    this.onAddMoreProducts,
  });

  /// When true (bottom nav), cart is a tab — use [onAddMoreProducts] to leave.
  final bool asTab;

  /// Returns shopper to Explore; cart items stay saved.
  final VoidCallback? onAddMoreProducts;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> with WidgetsBindingObserver {
  final _orderStore = EnquiryOrderStore.instance;
  final _priceRequestStore = PriceRequestStore.instance;
  final Map<String, String> _lastOrderStatuses = {};
  final Map<String, String> _lastPriceStatuses = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _orderStore.addListener(_onOrderStoreChanged);
    _priceRequestStore.addListener(_onPriceRequestChanged);
    if (!_orderStore.isReady) {
      // ignore: unawaited_futures
      _orderStore.init();
    }
    if (!_priceRequestStore.isReady) {
      // ignore: unawaited_futures
      _priceRequestStore.init();
    }
    _orderStore.startWatching();
    _priceRequestStore.startWatching();
    // ignore: unawaited_futures
    _orderStore.refreshFromBackend(silent: true);
    // ignore: unawaited_futures
    _priceRequestStore.refresh(silent: true);
    // ignore: unawaited_futures
    CartStore.instance.refreshCheckoutQuote();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _orderStore.stopWatching();
    _priceRequestStore.stopWatching();
    _orderStore.removeListener(_onOrderStoreChanged);
    _priceRequestStore.removeListener(_onPriceRequestChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // ignore: unawaited_futures
      _orderStore.pollNow();
      _orderStore.resumePolling();
      // ignore: unawaited_futures
      _priceRequestStore.refresh(silent: true);
    } else if (state == AppLifecycleState.paused) {
      _orderStore.pausePolling();
    }
  }

  void _onOrderStoreChanged() {
    if (!mounted) return;
    final s = context.s;
    for (final item in CartStore.instance.items) {
      final enquiryId =
          EnquiryCartProduct.enquiryIdFromProductId(item.product.id);
      if (enquiryId == null) continue;
      final order = _orderStore.orderForEnquiry(enquiryId);
      if (order == null) continue;
      final previous = _lastOrderStatuses[enquiryId];
      if (previous == 'placed' && order.status == 'confirming') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              s.enquiryOrderApprovedPlaceNow,
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      }
      _lastOrderStatuses[enquiryId] = order.status;
    }
    setState(() {});
  }

  void _onPriceRequestChanged() {
    if (!mounted) return;
    final s = context.s;
    for (final item in CartStore.instance.items) {
      final productId = item.product.identity;
      final request = _priceRequestStore.latestForProduct(productId);
      if (request == null) continue;
      final previous = _lastPriceStatuses[productId];
      if (previous == 'pending' && request.isAccepted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              s.priceOfferApprovedFor(item.product.name),
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
        final approved = request.hasActiveApprovedPrice
            ? request.activeApprovedPrice
            : request.requestedPrice;
        if (item.product.price != approved) {
          // ignore: unawaited_futures
          CartStore.instance.upsertProduct(
            item.product.copyWith(price: approved),
          );
        }
      }
      if (previous == 'pending' &&
          (request.isRejected || request.isLocked)) {
        final message = request.customerMessage.isNotEmpty
            ? request.customerMessage
            : (request.isLocked ? s.priceBidMaxMessage : s.increasingPriceMayHelp);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE53935),
            content: Text(
              message,
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      }
      // Do NOT auto-switch cart to listed on lock — user must tap
      // "Buy on average price as listed" or delete the product.
      _lastPriceStatuses[productId] = request.status;
    }
    setState(() {});
  }

  String? _priceBidCheckoutBlockReason(AppStrings s) {
    final store = CartStore.instance;
    for (final item in store.items) {
      if (EnquiryCartProduct.isEnquiryProductId(item.product.id)) continue;
      final request =
          _priceRequestStore.latestForProduct(item.product.identity);
      if (request == null) continue;

      if (!request.blocksCartLine(item.product.price)) continue;

      if (request.isLocked) {
        return s.bidsNotApprovedFor(item.product.name);
      }

      if (request.isPending) {
        return s.waitingPriceApprovalFor(item.product.name);
      }

      if (request.isRejected) {
        return request.customerMessage.isNotEmpty
            ? '${request.customerMessage} ${s.updateBidOrBuyListed}'
            : '${s.increasingPriceMayHelp} ${s.updateBidOrBuyListed}';
      }
    }
    return null;
  }

  bool _cartHasPendingPriceBids() {
    for (final item in CartStore.instance.items) {
      if (EnquiryCartProduct.isEnquiryProductId(item.product.id)) continue;
      final request =
          _priceRequestStore.latestForProduct(item.product.identity);
      if (request == null) continue;
      if (request.blocksCartLine(item.product.price)) return true;
    }
    return false;
  }

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  void _handleAddMoreProducts(BuildContext context) {
    if (widget.onAddMoreProducts != null) {
      widget.onAddMoreProducts!();
      return;
    }
    if (!widget.asTab && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  String? _enquiryCheckoutBlockReason(AppStrings s) {
    final store = CartStore.instance;
    for (final item in store.items) {
      final enquiryId =
          EnquiryCartProduct.enquiryIdFromProductId(item.product.id);
      if (enquiryId == null) continue;

      final order = _orderStore.orderForEnquiry(enquiryId);
      if (order == null) {
        return s.useRequestToOrderBeforeCheckout;
      }
      if (!order.isApproved) {
        return s.enquiryOrderWaitingApprovalPlaceAfter;
      }
    }
    return null;
  }

  bool _cartHasPendingEnquiryItems() {
    final store = CartStore.instance;
    for (final item in store.items) {
      final enquiryId =
          EnquiryCartProduct.enquiryIdFromProductId(item.product.id);
      if (enquiryId == null) continue;
      final order = _orderStore.orderForEnquiry(enquiryId);
      if (order == null || !order.isApproved) return true;
    }
    return false;
  }

  Future<void> _placeOrder(BuildContext context) async {
    final s = context.s;
    final store = CartStore.instance;
    if (store.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            s.cartEmptyAddBeforeOrder,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
      return;
    }

    // Soft refresh — never block checkout UI on slow/unreachable API.
    try {
      await Future.wait([
        _orderStore.refreshFromBackend(silent: true),
        _priceRequestStore.refresh(silent: true),
      ]).timeout(const Duration(seconds: 6));
    } catch (_) {
      // Use cached enquiry / bid status.
    }
    if (!mounted) return;

    // Mandatory size selection verification before checkout
    for (final item in store.items) {
      if (item.product.hasSizes &&
          (item.product.selectedSize == null ||
              item.product.selectedSize!.trim().isEmpty)) {
        final newSize = await ProductSizeSelectorSheet.show(
          context,
          product: item.product,
          actionLabel: 'Confirm Size & Continue',
        );
        if (!mounted) return;
        if (newSize == null || newSize.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFFE53935),
              content: Text(
                'Please select a size for ${item.product.name} before checkout',
                style: AppTheme.body(size: 13, color: AppColors.white),
              ),
            ),
          );
          return;
        }
        await store.upsertProduct(
          item.product.copyWith(selectedSize: newSize),
        );
      }
    }

    final enquiryBlock = _enquiryCheckoutBlockReason(s);
    if (enquiryBlock != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFE53935),
          content: Text(
            enquiryBlock,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
      return;
    }

    final priceBidBlock = _priceBidCheckoutBlockReason(s);
    if (priceBidBlock != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFE53935),
          content: Text(
            priceBidBlock,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
      return;
    }

    final profile = ProfileStore.instance;
    if (!PhoneValidation.isValidIndianMobile(profile.mobile)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            s.saveValidMobileBeforeOrder,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
          action: SnackBarAction(
            label: s.signIn,
            textColor: AppColors.white,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SignInScreen()),
              );
            },
          ),
        ),
      );
      return;
    }

    if (!AddressStore.instance.isReady) {
      await AddressStore.instance.init();
      if (!mounted) return;
    }

    final address = await CheckoutAddressSheet.show(
      context,
      orderTotal: store.orderTotal,
      formatPrice: _formatPrice,
    );
    if (!mounted) return;
    if (address == null) return;

    await CartPaymentScreen.open(
      context,
      deliveryAddress: address,
    );
  }

  String? _enquiryLineLabel(CartItem item, AppStrings s) {
    final enquiryId =
        EnquiryCartProduct.enquiryIdFromProductId(item.product.id);
    if (enquiryId == null) return null;
    final order = _orderStore.orderForEnquiry(enquiryId);
    if (order == null) return s.enquiryMatchLabel;
    return order.isApproved
        ? s.enquiryApprovedLabel
        : s.enquiryPendingApprovalLabel;
  }

  String? _priceBidLineLabel(CartItem item, AppStrings s) {
    if (EnquiryCartProduct.isEnquiryProductId(item.product.id)) return null;
    final request =
        _priceRequestStore.latestForProduct(item.product.identity);
    if (request == null) return null;
    if (request.isPending) {
      return s.bidWaitingApprovalLine(request.requestNumber);
    }
    if (request.isAccepted) {
      return request.hasActiveApprovedPrice
          ? s.bidApprovedWithPriceLine(
              request.requestNumber,
              '${request.activeApprovedPrice}',
            )
          : s.bidApprovedLine(request.requestNumber);
    }
    if (request.isLocked) {
      return item.product.price == request.listedPrice
          ? s.bidAverageListedLine(request.requestNumber)
          : s.bidDeclinedActionNeededLine(request.requestNumber);
    }
    if (request.isRejected) {
      return s.bidNotApprovedLeftLine(
        request.requestNumber,
        _priceRequestStore.bidsRemainingFor(item.product.identity),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final store = CartStore.instance;

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _AddMoreProductsButton(
                    onTap: () => _handleAddMoreProducts(context),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                child: ListenableBuilder(
                  listenable: store,
                  builder: (context, _) {
                    final label = store.isEmpty
                        ? s.empty
                        : store.isSyncing
                            ? s.syncing
                            : s.itemsCount(store.itemCount);
                    return Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textGray,
                        weight: FontWeight.w600,
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: store,
                  builder: (context, _) {
                    if (store.isEmpty) {
                      return _EmptyCart(
                        asTab: widget.asTab,
                        onAddMore: () => _handleAddMoreProducts(context),
                      );
                    }

                    final hasPendingEnquiry = _cartHasPendingEnquiryItems();
                    final hasPendingPriceBid = _cartHasPendingPriceBids();

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      children: [
                        if (hasPendingEnquiry) ...[
                          _EnquiryCartBanner(
                            liveUpdates: _orderStore.isWatching &&
                                _orderStore.hasPendingApproval,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (hasPendingPriceBid) ...[
                          const _PriceBidCartBanner(),
                          const SizedBox(height: 12),
                        ],
                        for (var i = 0; i < store.items.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _CartLine(
                            item: store.items[i],
                            formatPrice: _formatPrice,
                            enquiryOrderLabel:
                                _enquiryLineLabel(store.items[i], s) ??
                                    _priceBidLineLabel(store.items[i], s),
                            onOpen: () {
                              if (EnquiryCartProduct.isEnquiryProductId(
                                store.items[i].product.id,
                              )) {
                                return;
                              }
                              ProductDetailsScreen.open(
                                context,
                                product: store.items[i].product,
                                catalog: store.items
                                    .map((row) => row.product)
                                    .toList(),
                              );
                            },
                            onIncrement: () =>
                                store.increment(store.items[i].product),
                            onDecrement: () =>
                                store.decrement(store.items[i].product),
                            onRemove: () =>
                                store.remove(store.items[i].product),
                          ),
                        ],
                        const SizedBox(height: 18),
                        const CheckoutCouponField(),
                        const SizedBox(height: 12),
                        _CartPricingBreakdown(formatPrice: _formatPrice),
                      ],
                    );
                  },
                ),
              ),
              ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  if (store.isEmpty) return const SizedBox.shrink();
                  final blockReason = _enquiryCheckoutBlockReason(s) ??
                      _priceBidCheckoutBlockReason(s);
                  return _CartCheckoutBar(
                    orderTotal: store.orderTotal,
                    formatPrice: _formatPrice,
                    checkoutBlocked: blockReason != null,
                    blockReason: blockReason,
                    onPlaceOrder: () => _placeOrder(context),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddMoreProductsButton extends StatelessWidget {
  const _AddMoreProductsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.12),
            ),
            boxShadow: AppSurfaces.softLiftRound,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                size: 18,
                color: AppColors.primaryPurple.withValues(alpha: 0.9),
              ),
              const SizedBox(width: 6),
              Text(
                s.addMore,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({
    required this.asTab,
    required this.onAddMore,
  });

  final bool asTab;
  final VoidCallback onAddMore;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.lavender,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                size: 34,
                color: AppColors.primaryPurple.withValues(alpha: 0.55),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.cartEmpty,
              style: AppTheme.body(
                size: 16,
                color: AppColors.textDark,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.cartEmptyHint,
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 13, height: 1.4),
            ),
            const SizedBox(height: 18),
            PremiumButton(
              label: s.addMoreProducts,
              showArrow: false,
              onPressed: onAddMore,
            ),
          ],
        ),
      ),
    );
  }
}

class _CartPricingBreakdown extends StatelessWidget {
  const _CartPricingBreakdown({required this.formatPrice});

  final String Function(int) formatPrice;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final store = CartStore.instance;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
        boxShadow: AppSurfaces.softLift,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.priceDetails,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _BreakdownRow(
            label: s.productTotal,
            value: '₹${formatPrice(store.displaySubtotal)}',
          ),
          if (store.hasCoupon) ...[
            const SizedBox(height: 8),
            _BreakdownRow(
              label: '${s.discount} (${store.appliedCouponCode})',
              value: '-₹${formatPrice(store.couponDiscount)}',
            ),
          ],
          if (store.quoteLoading && store.checkoutCharges.isEmpty) ...[
            const SizedBox(height: 8),
            _BreakdownRow(
              label: s.deliveryCharge,
              value: s.calculating,
            ),
          ] else if (store.checkoutCharges.isNotEmpty) ...[
            for (final charge in store.checkoutCharges) ...[
              const SizedBox(height: 8),
              _BreakdownRow(
                label: charge.label,
                value: '₹${formatPrice(charge.amount)}',
              ),
            ],
          ] else if (store.showFreeDelivery) ...[
            const SizedBox(height: 8),
            _BreakdownRow(
              label: s.deliveryCharge,
              value: s.freeDelivery,
            ),
          ] else if (store.fallbackDeliveryCharge > 0) ...[
            const SizedBox(height: 8),
            _BreakdownRow(
              label: s.deliveryCharge,
              value: '₹${formatPrice(store.fallbackDeliveryCharge)}',
            ),
          ],
          if (store.showFreeDelivery) ...[
            const SizedBox(height: 6),
            Text(
              store.deliveryWaivedReason == 'items_threshold' || store.itemCount >= 3
                  ? s.freeDeliveryThreeProductsApplied
                  : s.freeDeliveryAbove1499,
              style: AppTheme.body(size: 11.5, color: AppColors.mint),
            ),
          ] else if (!store.quoteLoading && !store.showFreeDelivery) ...[
            const SizedBox(height: 6),
            Text(
              store.freeDeliveryItemsRemaining > 0
                  ? s.freeDeliveryProductsRemainingHint(store.freeDeliveryItemsRemaining)
                  : s.freeDeliveryAbove1499OrThreeProducts,
              style: AppTheme.body(size: 11.5, color: AppColors.textGray),
            ),
          ],
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
          ),
          const SizedBox(height: 10),
          _BreakdownRow(
            label: s.orderTotal,
            value: '₹${formatPrice(store.orderTotal)}',
            emphasized: true,
          ),
          const SizedBox(height: 6),
          Text(
            '${s.delivery}: ${AppConfig.deliveryModel == 'same_day' ? s.sameDay : AppConfig.deliveryModel}',
            style: AppTheme.body(size: 11.5, color: AppColors.textGray),
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.value,
    this.hint,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final String? hint;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTheme.body(
                  size: emphasized ? 14 : 13,
                  color: emphasized ? AppColors.textDark : AppColors.textGray,
                  weight: emphasized ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              if (hint != null) ...[
                const SizedBox(height: 2),
                Text(
                  hint!,
                  style: AppTheme.body(size: 10.5, color: AppColors.textGray),
                ),
              ],
            ],
          ),
        ),
        AppTheme.numberText(
          value,
          size: emphasized ? 17 : 14,
          color: emphasized ? AppColors.primaryPurple : AppColors.textDark,
          weight: emphasized ? FontWeight.w800 : FontWeight.w600,
        ),
      ],
    );
  }
}

class _PriceBidCartBanner extends StatelessWidget {
  const _PriceBidCartBanner();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE0A3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.tune_rounded,
            size: 20,
            color: AppColors.primaryPurple.withValues(alpha: 0.85),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s.priceBidBlockingCheckoutBanner,
              style: AppTheme.body(
                size: 12.5,
                color: AppColors.textDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EnquiryCartBanner extends StatelessWidget {
  const _EnquiryCartBanner({this.liveUpdates = false});

  final bool liveUpdates;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavender.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            liveUpdates ? Icons.autorenew_rounded : Icons.hourglass_top_rounded,
            size: 20,
            color: AppColors.primaryPurple.withValues(alpha: 0.85),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              liveUpdates
                  ? s.enquiryOrderAutoRefreshHint
                  : s.enquiryProductWaitingApprovalHint,
              style: AppTheme.body(
                size: 12.5,
                color: AppColors.textDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({
    required this.item,
    required this.formatPrice,
    this.enquiryOrderLabel,
    required this.onOpen,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final String Function(int) formatPrice;
  final String? enquiryOrderLabel;
  final VoidCallback onOpen;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final product = item.product;
    final image =
        product.galleryUrls.isNotEmpty ? product.galleryUrls.first : null;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: AppSurfaces.productCard(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onOpen,
            child: Container(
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
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: onOpen,
                  child: Text(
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
                ),
                if (product.hasSizes) ...[
                  const SizedBox(height: 2),
                  GestureDetector(
                    onTap: () async {
                      final newSize = await ProductSizeSelectorSheet.show(
                        context,
                        product: product,
                        initialSize: product.selectedSize,
                        actionLabel: 'Update Size',
                      );
                      if (newSize != null && newSize != product.selectedSize) {
                        await CartStore.instance.upsertProduct(
                          product.copyWith(selectedSize: newSize),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: product.selectedSize != null
                            ? AppColors.primaryPurple.withValues(alpha: 0.12)
                            : const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: product.selectedSize != null
                              ? AppColors.primaryPurple.withValues(alpha: 0.3)
                              : const Color(0xFFFFB74D),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.straighten_rounded,
                            size: 12,
                            color: product.selectedSize != null
                                ? AppColors.primaryPurple
                                : const Color(0xFFE65100),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            product.selectedSize != null
                                ? 'Size: ${product.selectedSize} (Change)'
                                : 'Select Size (Required)',
                            style: AppTheme.body(
                              size: 10.5,
                              color: product.selectedSize != null
                                  ? AppColors.primaryPurple
                                  : const Color(0xFFE65100),
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  enquiryOrderLabel ?? product.shopName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 11,
                    color: enquiryOrderLabel != null
                        ? AppColors.primaryPurple
                        : AppColors.textGray,
                    weight: enquiryOrderLabel != null
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    AppTheme.numberText(
                      '₹${formatPrice(product.price)}',
                      size: 14,
                      color: AppColors.textGray,
                    ),
                    Text(
                      ' × ${item.quantity}',
                      style: AppTheme.body(size: 12, color: AppColors.textGray),
                    ),
                    const Spacer(),
                    AppTheme.numberText(
                      '₹${formatPrice(item.lineTotal)}',
                      size: 15,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w800,
                    ),
                  ],
                ),
                _CartPriceBidPanel(
                  item: item,
                  formatPrice: formatPrice,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _QtyButton(
                      icon: Icons.remove_rounded,
                      onTap: onDecrement,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '${item.quantity}',
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.textDark,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _QtyButton(
                      icon: Icons.add_rounded,
                      onTap: onIncrement,
                    ),
                    const Spacer(),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onRemove,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                                color: Color(0xFFE53935),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                s.delete,
                                style: AppTheme.body(
                                  size: 12,
                                  color: const Color(0xFFE53935),
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartPriceBidPanel extends StatefulWidget {
  const _CartPriceBidPanel({
    required this.item,
    required this.formatPrice,
  });

  final CartItem item;
  final String Function(int) formatPrice;

  @override
  State<_CartPriceBidPanel> createState() => _CartPriceBidPanelState();
}

class _CartPriceBidPanelState extends State<_CartPriceBidPanel> {
  late int _offerPrice;
  bool _busy = false;

  CartItem get item => widget.item;
  HomeProduct get product => item.product;

  PriceRequestItem? get _request =>
      PriceRequestStore.instance.latestForProduct(product.identity);

  int get _listedPrice {
    final request = _request;
    if (request != null && request.listedPrice > 0) {
      return request.listedPrice;
    }
    return product.catalogListedPrice;
  }

  ({int min, int max, int listed}) get _bounds {
    final request = _request;
    return bargainBoundsFor(
      _listedPrice,
      minPrice: request?.minPrice ?? product.minPrice,
      maxPrice: request?.maxPrice ?? product.maxPrice,
    );
  }

  bool get _canShowBid {
    if (EnquiryCartProduct.isEnquiryProductId(product.id)) return false;
    final vendorId = product.vendorId?.trim() ?? '';
    if (vendorId.isEmpty) return false;
    if (!product.canAddToCart) return false;
    return true;
  }

  @override
  void initState() {
    super.initState();
    _syncOfferFromCart();
  }

  void _syncOfferFromCart() {
    final bounds = _bounds;
    _offerPrice = product.price.clamp(bounds.min, bounds.max);
  }

  @override
  void didUpdateWidget(covariant _CartPriceBidPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.product.identity != item.product.identity ||
        oldWidget.item.product.price != item.product.price ||
        oldWidget.item.product.listedPrice != item.product.listedPrice ||
        oldWidget.item.product.minPrice != item.product.minPrice ||
        oldWidget.item.product.maxPrice != item.product.maxPrice) {
      _syncOfferFromCart();
    }
  }

  Future<void> _useListedPrice() async {
    if (_busy) return;
    final s = context.s;
    setState(() => _busy = true);
    try {
      await CartStore.instance.upsertProduct(
        product.copyWith(price: _listedPrice),
      );
      final request = _request;
      if (request != null && request.isPending && !request.isLocked) {
        await PriceRequestStore.instance
            .withdrawPendingToListed(product.identity);
      }
      if (!mounted) return;
      setState(() => _offerPrice = _listedPrice);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            s.billingSetToAverageListed(widget.formatPrice(_listedPrice)),
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFE53935),
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitOffer() async {
    if (_busy) return;
    final s = context.s;
    if (!await ensureSignedIn(context)) return;

    final bounds = _bounds;
    final offer = _offerPrice.clamp(bounds.min, bounds.max);
    if (offer == bounds.listed) {
      await _useListedPrice();
      return;
    }

    // Above vendor minimum → direct cart price, no admin request.
    if (offer > bounds.min) {
      setState(() => _busy = true);
      try {
        await CartStore.instance.upsertProduct(
          product.copyWith(price: offer),
        );
        final request = _request;
        if (request != null && request.isPending && !request.isLocked) {
          await PriceRequestStore.instance
              .withdrawPendingToListed(product.identity);
        }
        if (!mounted) return;
        setState(() => _offerPrice = offer);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              s.aboveAveragePriceSetDirectOrder(widget.formatPrice(offer)),
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFFE53935),
            content: Text(
              e.toString().replaceFirst('Exception: ', ''),
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    setState(() => _busy = true);
    try {
      final result = await PriceRequestStore.instance.submit(
        product: product.copyWith(price: bounds.listed),
        requestedPrice: offer,
        listedPrice: bounds.listed,
        quantity: item.quantity,
      );
      await CartStore.instance.upsertProduct(
        product.copyWith(price: result.requestedPrice),
      );
      if (!mounted) return;
      setState(() => _offerPrice = result.requestedPrice);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            s.bidUpdatedLine(
              result.requestNumber,
              result.bidAttempt,
              result.maxBidAttempts,
            ),
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFE53935),
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_canShowBid) return const SizedBox.shrink();

    final s = context.s;
    final request = _request;
    final bounds = _bounds;
    final locked = request?.isLocked == true;
    final accepted = request?.isAccepted == true;
    final remaining =
        PriceRequestStore.instance.bidsRemainingFor(product.identity);

    if (accepted) {
      final approved = request!.hasActiveApprovedPrice
          ? request.activeApprovedPrice
          : request.requestedPrice;
      if (product.price != approved && approved > 0) {
        // Keep cart in sync with active approved price.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          CartStore.instance.upsertProduct(product.copyWith(price: approved));
        });
      }
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFA5D6A7)),
          ),
          child: Text(
            request.hasActiveApprovedPrice
                ? s.approvedReorder24hNoBid(widget.formatPrice(approved))
                : s.offerApprovedAtPrice(widget.formatPrice(approved)),
            style: AppTheme.body(
              size: 11,
              color: const Color(0xFF2E7D32),
              weight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      );
    }

    if (locked) {
      final atListed = product.price == _listedPrice;
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: atListed
                ? const Color(0xFFE8F5E9)
                : const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: atListed
                  ? const Color(0xFFA5D6A7)
                  : const Color(0xFFFFCDD2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                atListed
                    ? s.billingSetToAverageListed(
                        widget.formatPrice(_listedPrice),
                      )
                    : (request?.customerMessage.isNotEmpty == true
                        ? request!.customerMessage
                        : s.priceBidMaxMessage),
                style: AppTheme.body(size: 11, height: 1.35),
              ),
              if (!atListed) ...[
                const SizedBox(height: 8),
                Text(
                  s.cartBlockedUntilDeleteOrBuyListed,
                  style: AppTheme.body(
                    size: 10.5,
                    color: const Color(0xFFC62828),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _useListedPrice,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(
                      _busy ? s.updating : s.buyOnAverageListedPrice,
                      style: AppTheme.body(
                        size: 12,
                        weight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (bounds.min >= bounds.max) return const SizedBox.shrink();

    final sliderValue = offerPriceToSlider(
      offerPrice: _offerPrice.clamp(bounds.min, bounds.max),
      minPrice: bounds.min,
      listedPrice: bounds.listed,
      maxPrice: bounds.max,
    );
    final dirty = _offerPrice != product.price;
    final atListed = _offerPrice == bounds.listed;
    final instant = isInstantCheckoutOffer(
      offerPrice: _offerPrice,
      minPrice: bounds.min,
      listedPrice: bounds.listed,
    );
    final canAct = !_busy &&
        (atListed ||
            dirty ||
            instant ||
            (request?.isRejected == true && !atListed));
    final buttonLabel = instant && !atListed
        ? s.setPriceDirectOrder
        : request == null
            ? (atListed ? s.useListedLabel : s.sendOfferLabel)
            : (request.isPending
                ? (atListed ? s.cancelBidListedLabel : s.updateOfferLabel)
                : (atListed ? s.buyAtListedLabel : s.rebidLabel));

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                s.yourPriceLabel,
                style: AppTheme.body(
                  size: 11,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                request == null
                    ? s.chancesRemaining(remaining)
                    : s.bidRequestLeftLine(request.requestNumber, remaining),
                style: AppTheme.body(size: 10, color: AppColors.textGray),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AppTheme.numberText(
            '₹${widget.formatPrice(_offerPrice.clamp(bounds.min, bounds.max))}',
            size: 16,
            color: AppColors.primaryPurple,
            weight: FontWeight.w800,
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: sliderValue,
              onChanged: _busy
                  ? null
                  : (value) {
                      setState(() {
                        _offerPrice = sliderToOfferPrice(
                          slider: value,
                          minPrice: bounds.min,
                          listedPrice: bounds.listed,
                          maxPrice: bounds.max,
                        );
                      });
                    },
            ),
          ),
          Row(
            children: [
              Text(
                '₹${widget.formatPrice(bounds.min)}',
                style: AppTheme.body(size: 10, color: AppColors.textGray),
              ),
              const Spacer(),
              Text(
                s.avgPriceValue(widget.formatPrice(bounds.listed)),
                style: AppTheme.body(size: 10, color: AppColors.textGray),
              ),
              const Spacer(),
              Text(
                '₹${widget.formatPrice(bounds.max)}',
                style: AppTheme.body(size: 10, color: AppColors.textGray),
              ),
            ],
          ),
          if (request?.isRejected == true &&
              request!.customerMessage.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              request.customerMessage,
              style: AppTheme.body(
                size: 10.5,
                color: const Color(0xFFC62828),
                height: 1.3,
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: !canAct
                  ? null
                  : () {
                      if (atListed) {
                        _useListedPrice();
                      } else {
                        _submitOffer();
                      }
                    },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryPurple,
                side: BorderSide(
                  color: AppColors.primaryPurple.withValues(alpha: 0.45),
                ),
                padding: const EdgeInsets.symmetric(vertical: 8),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(
                _busy ? s.saving : buttonLabel,
                style: AppTheme.body(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AppColors.primaryPurple,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.lavender,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, size: 16, color: AppColors.primaryPurple),
        ),
      ),
    );
  }
}

class _CartCheckoutBar extends StatelessWidget {
  const _CartCheckoutBar({
    required this.orderTotal,
    required this.formatPrice,
    required this.checkoutBlocked,
    required this.onPlaceOrder,
    this.blockReason,
  });

  final int orderTotal;
  final String Function(int) formatPrice;
  final bool checkoutBlocked;
  final String? blockReason;
  final VoidCallback onPlaceOrder;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.98),
        border: Border(
          top: BorderSide(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: CartStore.instance,
          builder: (context, _) {
            // Do not gate Place order on cart sync — sync can fail/retry and
            // previously left the button spinning forever.
            final blocked = checkoutBlocked;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: PremiumButton(
                    label: checkoutBlocked
                        ? s.waitingApproval
                        : s.placeOrder,
                    showArrow: false,
                    icon: Icons.local_shipping_outlined,
                    size: PremiumButtonSize.compact,
                    onPressed: blocked
                        ? () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: const Color(0xFFE53935),
                                content: Text(
                                  blockReason ??
                                      s.checkoutBlockedUntilApproval,
                                  style: AppTheme.body(
                                    size: 13,
                                    color: AppColors.white,
                                  ),
                                ),
                              ),
                            );
                          }
                        : onPlaceOrder,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s.orderTotal,
                      style: AppTheme.body(
                        size: 11,
                        color: AppColors.textGray,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AppTheme.numberText(
                      '₹${formatPrice(orderTotal)}',
                      size: 20,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w800,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
