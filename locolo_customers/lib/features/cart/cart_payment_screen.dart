import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/cart/cart_store.dart';
import '../../core/config/api_config.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/payment/payment_method.dart';
import '../../core/payment/payment_processor.dart';
import '../../core/profile/address_store.dart';
import '../../core/profile/profile_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';
import 'cart_order_success_screen.dart';
import 'widgets/checkout_coupon_field.dart';
import 'widgets/upi_payment_panel.dart';

class CartPaymentScreen extends StatefulWidget {
  const CartPaymentScreen({
    super.key,
    this.deliveryAddress,
    this.upiOnly = false,
  });

  final CustomerAddress? deliveryAddress;

  /// When true (or cart has enquiry lines), COD is hidden and UPI is required.
  final bool upiOnly;

  static Future<bool?> open(
    BuildContext context, {
    CustomerAddress? deliveryAddress,
    bool upiOnly = false,
  }) {
    return Navigator.of(context).push<bool>(
      FadeSlidePageRoute(
        page: CartPaymentScreen(
          deliveryAddress: deliveryAddress,
          upiOnly: upiOnly,
        ),
      ),
    );
  }

  @override
  State<CartPaymentScreen> createState() => _CartPaymentScreenState();
}

class _CartPaymentScreenState extends State<CartPaymentScreen> {
  PaymentMethod? _selected;
  bool _placingOrder = false;
  PaymentResult? _paymentResult;

  bool get _upiOnly =>
      widget.upiOnly || CartStore.instance.hasEnquiryItems;

  List<PaymentMethod> get _availableMethods => _upiOnly
      ? const [PaymentMethod.upi]
      : PaymentMethod.values;

  @override
  void initState() {
    super.initState();
    CartStore.instance.addListener(_onCartStoreChanged);
    if (_upiOnly) {
      _selected = PaymentMethod.upi;
    }
    // ignore: unawaited_futures
    CartStore.instance.refreshCheckoutQuote();
  }

  @override
  void dispose() {
    CartStore.instance.removeListener(_onCartStoreChanged);
    super.dispose();
  }

  void _onCartStoreChanged() {
    if (mounted) setState(() {});
  }

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  bool get _canPlaceOrder {
    if (_placingOrder) return false;
    if (_upiOnly && _selected != PaymentMethod.upi) return false;
    if (_selected == PaymentMethod.cod) return true;
    // After UPI confirm, allow retry place-order with same txn (no new UPI).
    if (_selected == PaymentMethod.upi &&
        _paymentResult != null &&
        _paymentResult!.success &&
        (_paymentResult!.transactionId ?? '').trim().isNotEmpty) {
      return true;
    }
    return false;
  }

  String? _placeOrderHint(AppStrings s) {
    if (_selected == null) {
      return _upiOnly ? s.enquiryUpiOnlyHint : s.selectPaymentMethod;
    }
    if (_selected == PaymentMethod.upi) {
      if (_paymentResult != null &&
          _paymentResult!.success &&
          (_paymentResult!.transactionId ?? '').trim().isNotEmpty) {
        return s.upiConfirmedRetryHint;
      }
      return s.chooseUpiAppAndSend;
    }
    return null;
  }

  void _selectMethod(PaymentMethod method) {
    if (_upiOnly && method != PaymentMethod.upi) return;
    setState(() {
      _selected = method;
      _paymentResult = null;
    });
  }

  Future<void> _onUpiPaymentComplete(PaymentResult result) async {
    if (!mounted) return;
    final s = context.s;
    setState(() => _paymentResult = result);
    if (!result.success) {
      showAppWarning(
        context,
        result.message ?? s.upiPaymentFailedTryAgain,
      );
      return;
    }
    await _placeOrder(
      method: PaymentMethod.upi,
      paymentResult: result,
    );
  }

  Future<void> _placeOrder({
    PaymentMethod? method,
    PaymentResult? paymentResult,
  }) async {
    final s = context.s;
    final selected = method ?? _selected;
    if (selected == null) {
      showAppWarning(
        context,
        _upiOnly ? s.enquiryUpiOnlyHint : s.selectPaymentMethod,
      );
      return;
    }
    if (_upiOnly && selected != PaymentMethod.upi) {
      showAppWarning(context, s.enquiryUpiOnlyHint);
      return;
    }
    if (_placingOrder) return;
    if (selected == PaymentMethod.upi &&
        (paymentResult == null || !paymentResult.success)) {
      showAppWarning(
        context,
        s.chooseUpiAppAndSend,
      );
      return;
    }

    final sessionOk = await ProfileStore.instance.ensureSessionStillAllowed();
    if (!mounted) return;
    if (!sessionOk) {
      showAppWarning(
        context,
        s.passwordChangedSignInAgain,
      );
      return;
    }

    setState(() => _placingOrder = true);
    try {
      try {
        await ApiConfig.resolve();
      } catch (_) {
        await ApiConfig.recover();
      }
      final cart = CartStore.instance;
      final order = await cart.placeOrder(
        paymentMethod: selected.id,
        paymentStatus: selected == PaymentMethod.cod ? 'cod' : 'pending',
        paymentDetail: selected == PaymentMethod.cod
            ? s.payOnDelivery
            : (paymentResult?.detail ?? _paymentResult?.detail ?? selected.title(s)),
        paymentTransactionId:
            paymentResult?.transactionId ?? _paymentResult?.transactionId,
        deliveryAddress: widget.deliveryAddress?.deliveryLineForOps,
        platformFee: 0,
        otherCharges: 0,
      );
      if (!mounted) return;
      await CartOrderSuccessScreen.open(
        context,
        order: order,
        paymentMethod: selected,
        paymentDetail: selected == PaymentMethod.cod
            ? null
            : (paymentResult?.detail ?? _paymentResult?.detail),
      );
    } catch (error) {
      if (!mounted) return;
      _showPlaceError(error, s);
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  void _showPlaceError(Object error, AppStrings s) {
    var message = error
        .toString()
        .replaceFirst('Exception: ', '')
        .replaceFirst('Bad state: ', '')
        .replaceFirst('StateError: ', '')
        .trim();
    if (message.contains('No backend reachable') ||
        message.contains('Connection refused') ||
        message.contains('SocketException') ||
        message.contains('ClientException') ||
        message.contains('TimeoutException')) {
      message = s.serverUnreachableRetryDev;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: const Color(0xFFE53935),
        content: Text(
          message.isEmpty
              ? s.couldNotPlaceOrderCheckConnection
              : message,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final store = CartStore.instance;
    final profile = ProfileStore.instance;
    final marketShort = AppBrand.market.split(',').first.trim();

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed:
                          _placingOrder ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: AppColors.primaryPurple,
                      tooltip: s.back,
                    ),
                    Expanded(
                      child: Text(
                        s.payment,
                        style: AppTheme.headingSerif(
                          size: 24,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    16 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    if (widget.deliveryAddress != null) ...[
                      _DeliveryAddressCard(address: widget.deliveryAddress!),
                      const SizedBox(height: 12),
                    ],
                    const CheckoutCouponField(),
                    const SizedBox(height: 12),
                    _OrderSummaryCard(
                      itemCount: store.itemCount,
                      itemsTotal: store.displaySubtotal,
                      checkoutCharges: store.checkoutCharges,
                      quoteLoading: store.quoteLoading,
                      couponCode: store.appliedCouponCode,
                      couponDiscount: store.couponDiscount,
                      orderTotal: store.orderTotal,
                      marketShort: marketShort,
                      customerName: profile.name.trim(),
                      customerMobile: profile.mobile.trim(),
                      formatPrice: _formatPrice,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      s.choosePaymentMethod,
                      style: AppTheme.body(
                        size: 15,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _upiOnly ? s.enquiryUpiOnlyHint : s.paymentMethodHint,
                      style: AppTheme.body(size: 12.5, color: AppColors.textGray),
                    ),
                    const SizedBox(height: 14),
                    for (final method in _availableMethods) ...[
                      _PaymentMethodTile(
                        method: method,
                        selected: _selected == method,
                        onTap: _placingOrder ? null : () => _selectMethod(method),
                      ),
                      if (_selected == method && method == PaymentMethod.upi)
                        UpiPaymentPanel(
                          amountInr: store.orderTotal,
                          formatPrice: _formatPrice,
                          isPlacingOrder: _placingOrder,
                          onPaymentComplete: _onUpiPaymentComplete,
                        ),
                      if (method != _availableMethods.last)
                        const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
              if (_selected != PaymentMethod.upi)
                _PaymentFooter(
                  orderTotal: store.orderTotal,
                  formatPrice: _formatPrice,
                  canPlaceOrder: _canPlaceOrder,
                  isLoading: _placingOrder,
                  hint: _placeOrderHint(s),
                  onPlaceOrder: () {
                    if (!_canPlaceOrder) {
                      showAppWarning(
                        context,
                        _placeOrderHint(s) ?? s.selectCodToPlaceOrder,
                      );
                      return;
                    }
                    _placeOrder();
                  },
                )
              else if (_paymentResult != null &&
                  _paymentResult!.success &&
                  (_paymentResult!.transactionId ?? '').trim().isNotEmpty)
                _PaymentFooter(
                  orderTotal: store.orderTotal,
                  formatPrice: _formatPrice,
                  canPlaceOrder: _canPlaceOrder,
                  isLoading: _placingOrder,
                  placeLabel: s.retryPlaceOrder,
                  hint: _placeOrderHint(s),
                  onPlaceOrder: () {
                    if (!_canPlaceOrder) {
                      showAppWarning(
                        context,
                        _placeOrderHint(s) ?? s.chooseUpiAppAndSend,
                      );
                      return;
                    }
                    _placeOrder(
                      method: PaymentMethod.upi,
                      paymentResult: _paymentResult,
                    );
                  },
                )
              else
                _PaymentTotalBar(
                  orderTotal: store.orderTotal,
                  formatPrice: _formatPrice,
                  hint: _placeOrderHint(s),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeliveryAddressCard extends StatelessWidget {
  const _DeliveryAddressCard({required this.address});

  final CustomerAddress address;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: AppSurfaces.card(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${s.deliverTo} · ${address.displayTitle}',
            style: AppTheme.body(
              size: 12,
              color: AppColors.primaryPurple,
              weight: FontWeight.w800,
            ),
          ),
          if (address.savedAs.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              address.label,
              style: AppTheme.body(
                size: 11,
                color: AppColors.textGray,
                weight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            address.singleLine,
            style: AppTheme.body(size: 13, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.itemCount,
    required this.itemsTotal,
    required this.checkoutCharges,
    required this.quoteLoading,
    required this.couponCode,
    required this.couponDiscount,
    required this.orderTotal,
    required this.marketShort,
    required this.customerName,
    required this.customerMobile,
    required this.formatPrice,
  });

  final int itemCount;
  final int itemsTotal;
  final List<CheckoutChargeLine> checkoutCharges;
  final bool quoteLoading;
  final String couponCode;
  final int couponDiscount;
  final int orderTotal;
  final String marketShort;
  final String customerName;
  final String customerMobile;
  final String Function(int) formatPrice;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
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
            s.orderSummary,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _SummaryRow(
            label: s.items,
            value: '${s.itemsCount(itemCount)} · $marketShort',
          ),
          if (customerName.length >= 2) ...[
            const SizedBox(height: 6),
            _SummaryRow(label: s.name, value: customerName),
          ],
          if (customerMobile.isNotEmpty) ...[
            const SizedBox(height: 6),
            _SummaryRow(label: s.mobile, value: customerMobile),
          ],
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            label: s.productTotal,
            value: '₹${formatPrice(itemsTotal)}',
          ),
          if (couponDiscount > 0 && couponCode.isNotEmpty) ...[
            const SizedBox(height: 6),
            _SummaryRow(
              label: '${s.discount} ($couponCode)',
              value: '-₹${formatPrice(couponDiscount)}',
            ),
          ],
          if (quoteLoading && checkoutCharges.isEmpty) ...[
            const SizedBox(height: 6),
            _SummaryRow(label: s.deliveryCharge, value: s.calculating),
          ] else if (checkoutCharges.isNotEmpty) ...[
            for (final charge in checkoutCharges) ...[
              const SizedBox(height: 6),
              _SummaryRow(
                label: charge.label,
                value: '₹${formatPrice(charge.amount)}',
              ),
            ],
          ] else if (CartStore.instance.showFreeDelivery) ...[
            const SizedBox(height: 6),
            _SummaryRow(label: s.deliveryCharge, value: s.freeDelivery),
          ] else if (CartStore.instance.fallbackDeliveryCharge > 0) ...[
            const SizedBox(height: 6),
            _SummaryRow(
              label: s.deliveryCharge,
              value: '₹${formatPrice(CartStore.instance.fallbackDeliveryCharge)}',
            ),
          ],
          if (CartStore.instance.showFreeDelivery) ...[
            const SizedBox(height: 4),
            Text(
              CartStore.instance.deliveryWaivedReason == 'items_threshold' ||
                      CartStore.instance.itemCount >= 3
                  ? s.freeDeliveryThreeProductsApplied
                  : s.freeDeliveryAbove1499,
              style: AppTheme.body(size: 11.5, color: AppColors.mint),
            ),
          ] else if (!quoteLoading && !CartStore.instance.showFreeDelivery) ...[
            const SizedBox(height: 4),
            Text(
              CartStore.instance.freeDeliveryItemsRemaining > 0
                  ? s.freeDeliveryProductsRemainingHint(
                      CartStore.instance.freeDeliveryItemsRemaining,
                    )
                  : s.freeDeliveryAbove1499OrThreeProducts,
              style: AppTheme.body(size: 11.5, color: AppColors.textGray),
            ),
          ],
          const SizedBox(height: 10),
          _SummaryRow(
            label: s.orderTotal,
            value: '₹${formatPrice(orderTotal)}',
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTheme.body(
              size: emphasized ? 14 : 12.5,
              color: emphasized ? AppColors.textDark : AppColors.textGray,
              weight: emphasized ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTheme.body(
              size: emphasized ? 15 : 12.5,
              color: emphasized ? AppColors.primaryPurple : AppColors.textDark,
              weight: emphasized ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? AppColors.primaryPurple.withValues(alpha: 0.55)
                  : AppColors.primaryPurple.withValues(alpha: 0.08),
              width: selected ? 1.6 : 1,
            ),
            boxShadow: selected ? AppSurfaces.softLift : null,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primaryPurple.withValues(alpha: 0.12)
                      : AppColors.lavender,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  method.icon,
                  size: 22,
                  color: AppColors.primaryPurple.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.title(s),
                      style: AppTheme.body(
                        size: 14,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      method.subtitle(s),
                      style: AppTheme.body(
                        size: 11.5,
                        color: AppColors.textGray,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? AppColors.primaryPurple
                        : AppColors.primaryPurple.withValues(alpha: 0.25),
                    width: selected ? 6 : 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentFooter extends StatelessWidget {
  const _PaymentFooter({
    required this.orderTotal,
    required this.formatPrice,
    required this.canPlaceOrder,
    required this.isLoading,
    required this.onPlaceOrder,
    this.hint,
    this.placeLabel,
  });

  final int orderTotal;
  final String Function(int) formatPrice;
  final bool canPlaceOrder;
  final bool isLoading;
  final VoidCallback onPlaceOrder;
  final String? hint;
  final String? placeLabel;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hint != null) ...[
              Text(
                hint!,
                textAlign: TextAlign.center,
                style: AppTheme.body(size: 11.5, color: AppColors.textGray),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: PremiumButton(
                    label: isLoading
                        ? s.placing
                        : (placeLabel ?? s.placeOrder),
                    showArrow: false,
                    icon: Icons.local_shipping_outlined,
                    size: PremiumButtonSize.compact,
                    isLoading: isLoading,
                    onPressed: isLoading ? null : onPlaceOrder,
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
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentTotalBar extends StatelessWidget {
  const _PaymentTotalBar({
    required this.orderTotal,
    required this.formatPrice,
    this.hint,
  });

  final int orderTotal;
  final String Function(int) formatPrice;
  final String? hint;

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
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            if (hint != null) ...[
              Text(
                hint!,
                textAlign: TextAlign.center,
                style: AppTheme.body(size: 11.5, color: AppColors.textGray),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  s.orderTotal,
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.textGray,
                    weight: FontWeight.w600,
                  ),
                ),
                AppTheme.numberText(
                  '₹${formatPrice(orderTotal)}',
                  size: 20,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w800,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
