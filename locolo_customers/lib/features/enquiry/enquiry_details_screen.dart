import 'package:flutter/material.dart';

import '../../core/cart/cart_store.dart';
import '../../core/enquiry/enquiry_cart_product.dart';
import '../../core/enquiry/enquiry_order_store.dart';
import '../../core/enquiry/enquiry_store.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/mock/enquiry_mock_data.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/profile/profile_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_validation.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';
import '../cart/cart_payment_screen.dart';
import '../cart/checkout_address_sheet.dart';
import '../profile/sign_in_screen.dart';
import 'widgets/enquiry_photo_image.dart';

class EnquiryDetailsScreen extends StatefulWidget {
  const EnquiryDetailsScreen({
    super.key,
    required this.enquiry,
  });

  final EnquiryItem enquiry;

  static Future<void> open(BuildContext context, EnquiryItem enquiry) {
    return Navigator.of(context).push(
      FadeSlidePageRoute<void>(
        page: EnquiryDetailsScreen(enquiry: enquiry),
      ),
    );
  }

  @override
  State<EnquiryDetailsScreen> createState() => _EnquiryDetailsScreenState();
}

class _EnquiryDetailsScreenState extends State<EnquiryDetailsScreen>
    with WidgetsBindingObserver {
  late EnquiryItem _enquiry;
  bool _refreshing = false;
  bool _requestingOrder = false;
  bool _placingOrder = false;
  String? _lastOrderStatus;
  final _store = EnquiryStore.instance;
  final _orderStore = EnquiryOrderStore.instance;

  bool get _liveUpdates =>
      _store.isWatching &&
      (_enquiry.status == EnquiryStatus.searching ||
          _existingOrder?.isPendingApproval == true ||
          _existingOrder?.isTrackable == true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enquiry = widget.enquiry;
    _store.addListener(_onStoreChanged);
    _orderStore.addListener(_onOrderStoreChanged);
    if (!_orderStore.isReady) {
      // ignore: unawaited_futures
      _orderStore.init();
    }
    _store.startWatching();
    _store.focusEnquiry(_enquiry.id);
    _orderStore.startWatching();
    _orderStore.focusEnquiry(_enquiry.id);
    // ignore: unawaited_futures
    _refresh(silent: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _store.focusEnquiry(null);
    _store.stopWatching();
    _orderStore.focusEnquiry(null);
    _orderStore.stopWatching();
    _store.removeListener(_onStoreChanged);
    _orderStore.removeListener(_onOrderStoreChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // ignore: unawaited_futures
      _refresh(silent: true);
      _store.resumePolling();
      _orderStore.resumePolling();
    } else if (state == AppLifecycleState.paused) {
      _store.pausePolling();
      _orderStore.pausePolling();
    }
  }

  void _onStoreChanged() {
    final latest = _store.byId(_enquiry.id);
    if (!mounted) return;
    if (latest != null) {
      final statusChanged = latest.status != _enquiry.status;
      setState(() => _enquiry = latest);
      if (statusChanged) _notifyStatusChange(latest);
    } else {
      setState(() {});
    }
  }

  void _onOrderStoreChanged() {
    if (!mounted) return;
    final s = context.s;
    final order = _existingOrder;
    final nextStatus = order?.status;
    if (_lastOrderStatus == 'placed' && nextStatus == 'confirming') {
      _showSnack(s.orderRequestApprovedTapPlaceOrder);
    }
    _lastOrderStatus = nextStatus;
    setState(() {});
  }

  void _notifyStatusChange(EnquiryItem latest) {
    final s = context.s;
    final message = switch (latest.status) {
      EnquiryStatus.found =>
        latest.orderPrice != null && latest.orderPrice! > 0
            ? s.productFoundPriceConfirmed
            : s.productFoundInMarket,
      EnquiryStatus.notFound => s.productNotFoundUpdate,
      EnquiryStatus.searching => null,
    };
    if (message != null) _showSnack(message);
  }

  void _showSnack(String message) {
    if (!mounted) return;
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

  Future<void> _refresh({bool silent = false}) async {
    if (!silent) setState(() => _refreshing = true);
    await Future.wait([
      _store.refreshOne(_enquiry.id),
      _orderStore.refreshFromBackend(silent: true),
    ]);
    if (!mounted) return;
    final latest = _store.byId(_enquiry.id);
    setState(() {
      if (latest != null) _enquiry = latest;
      _lastOrderStatus = _existingOrder?.status;
      if (!silent) _refreshing = false;
    });
  }

  EnquiryOrder? get _existingOrder => _orderStore.orderForEnquiry(_enquiry.id);

  Future<void> _onRequestOrder() async {
    if (!_enquiry.canRequestOrder || _requestingOrder) return;
    final s = context.s;

    setState(() => _requestingOrder = true);
    try {
      await _orderStore.place(enquiry: _enquiry, quantity: 1);
      if (!mounted) return;
      _lastOrderStatus = _existingOrder?.status;
      setState(() => _requestingOrder = false);
      _showSnack(s.orderRequestSentWaitingApproval);
    } catch (error) {
      if (!mounted) return;
      setState(() => _requestingOrder = false);
      final message = error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFE53935),
          content: Text(
            message.isNotEmpty ? message : s.couldNotRequestOrder,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    }
  }

  Future<void> _onPlaceOrder() async {
    final order = _existingOrder;
    if (order == null || !order.isApproved || _placingOrder) return;
    final s = context.s;

    final profile = ProfileStore.instance;
    if (!PhoneValidation.isValidIndianMobile(profile.mobile)) {
      _showSnack(s.saveValidMobileBeforeOrder);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SignInScreen()),
      );
      return;
    }

    setState(() => _placingOrder = true);
    try {
      await _orderStore.refreshFromBackend(silent: true);
      final latestOrder = _existingOrder;
      if (latestOrder == null || !latestOrder.isApproved) {
        throw Exception(s.orderWaitingAdminApproval);
      }

      await CartStore.instance.add(EnquiryCartProduct.fromEnquiry(_enquiry));
      if (!mounted) return;
      setState(() => _placingOrder = false);

      final address = await CheckoutAddressSheet.show(
        context,
        orderTotal: CartStore.instance.orderTotal,
        formatPrice: (price) {
          final str = price.toString();
          if (str.length <= 3) return str;
          return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
        },
      );
      if (!mounted || address == null) return;

      await CartPaymentScreen.open(
        context,
        deliveryAddress: address,
        upiOnly: true,
      );
      if (!mounted) return;
      await _refresh(silent: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _placingOrder = false);
      final message = error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFE53935),
          content: Text(
            message.isNotEmpty ? message : s.couldNotPlaceOrder,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _EnquiryDetailsBody(
      enquiry: _enquiry,
      refreshing: _refreshing,
      liveUpdates: _liveUpdates,
      requestingOrder: _requestingOrder,
      placingOrder: _placingOrder,
      existingOrder: _existingOrder,
      onRefresh: () => _refresh(),
      onRequestOrder: _onRequestOrder,
      onPlaceOrder: _onPlaceOrder,
    );
  }
}

class _EnquiryDetailsBody extends StatelessWidget {
  const _EnquiryDetailsBody({
    required this.enquiry,
    required this.refreshing,
    required this.liveUpdates,
    required this.requestingOrder,
    required this.placingOrder,
    required this.existingOrder,
    required this.onRefresh,
    required this.onRequestOrder,
    required this.onPlaceOrder,
  });

  final EnquiryItem enquiry;
  final bool refreshing;
  final bool liveUpdates;
  final bool requestingOrder;
  final bool placingOrder;
  final EnquiryOrder? existingOrder;
  final Future<void> Function() onRefresh;
  final VoidCallback onRequestOrder;
  final VoidCallback onPlaceOrder;

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final hasOrder = existingOrder != null;

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: RefreshIndicator(
            color: AppColors.primaryPurple,
            onRefresh: onRefresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Row(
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
                        s.enquiryTrackTitle,
                        style: AppTheme.headingSerif(
                          size: 22,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                    if (refreshing)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else if (liveUpdates)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lavender,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color:
                                AppColors.primaryPurple.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.autorenew_rounded,
                              size: 13,
                              color: AppColors.primaryPurple
                                  .withValues(alpha: 0.85),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              s.live,
                              style: AppTheme.body(
                                size: 11,
                                color: AppColors.primaryPurple,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                if (liveUpdates) ...[
                  const SizedBox(height: 8),
                  Text(
                    s.statusUpdatesAutomatically,
                    style: AppTheme.body(
                      size: 11,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _EnquiryStatusBanner(enquiry: enquiry, existingOrder: existingOrder),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppSurfaces.productCard(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        enquiry.productName,
                        style: AppTheme.body(
                          size: 18,
                          color: AppColors.textDark,
                          weight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        enquiry.id,
                        style: AppTheme.body(size: 11.5, color: AppColors.textGray),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        enquiry.description,
                        style: AppTheme.body(size: 13.5, height: 1.4),
                      ),
                      if (enquiry.photoPath != null &&
                          enquiry.photoPath!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            height: 180,
                            width: double.infinity,
                            child: buildEnquiryPhoto(
                              path: enquiry.photoPath,
                              fallbackColor:
                                  enquiry.accentColor ?? AppColors.lavender,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (enquiry.status == EnquiryStatus.found &&
                    enquiry.orderPrice != null &&
                    enquiry.orderPrice! > 0) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8FAF3),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.mint.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.productFoundLabel,
                          style: AppTheme.body(
                            size: 14,
                            color: const Color(0xFF1B5E20),
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        AppTheme.numberText(
                          '₹${_formatPrice(enquiry.orderPrice!)}',
                          size: 22,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w800,
                        ),
                        if (enquiry.orderMatchNote != null &&
                            enquiry.orderMatchNote!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            enquiry.orderMatchNote!,
                            style: AppTheme.body(size: 12.5, height: 1.4),
                          ),
                        ],
                        if (enquiry.responseNote != null &&
                            enquiry.responseNote!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            enquiry.responseNote!,
                            style: AppTheme.body(
                              size: 12,
                              color: AppColors.textGray,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (enquiry.updates.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    s.statusTimelineTitle,
                    style: AppTheme.headingSerif(
                      size: 18,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final update in enquiry.updates) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: AppSurfaces.productCard(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            update.title,
                            style: AppTheme.body(
                              size: 13.5,
                              color: AppColors.textDark,
                              weight: FontWeight.w700,
                            ),
                          ),
                          if (update.note.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              update.note,
                              style: AppTheme.body(size: 12.5, height: 1.35),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
                if (hasOrder) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.lavender.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primaryPurple.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.orderRequestIdLabel(existingOrder!.id),
                          style: AppTheme.body(
                            size: 13,
                            color: AppColors.textDark,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          existingOrder!.statusLabel,
                          style: AppTheme.body(
                            size: 12.5,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          existingOrder!.isApproved
                              ? s.orderApprovedTapPlaceOrderHint
                              : s.orderWaitingAdminApprovalHint,
                          style: AppTheme.body(size: 12, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                if (enquiry.status == EnquiryStatus.found &&
                    enquiry.canRequestOrder &&
                    !hasOrder)
                  PremiumButton(
                    label: requestingOrder
                        ? s.sendingRequestEllipsis
                        : s.requestToOrder,
                    expanded: true,
                    showArrow: false,
                    icon: Icons.shopping_bag_outlined,
                    isLoading: requestingOrder,
                    onPressed: requestingOrder ? null : onRequestOrder,
                  )
                else if (hasOrder && existingOrder!.isPendingApproval)
                  PremiumButton(
                    label: s.waitingForAdminApproval,
                    expanded: true,
                    showArrow: false,
                    icon: Icons.hourglass_top_rounded,
                    onPressed: null,
                  )
                else if (hasOrder && existingOrder!.isApproved)
                  PremiumButton(
                    label: placingOrder
                        ? s.openingPaymentEllipsis
                        : s.placeOrder,
                    expanded: true,
                    showArrow: false,
                    icon: Icons.payments_outlined,
                    isLoading: placingOrder,
                    onPressed: placingOrder ? null : onPlaceOrder,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EnquiryStatusBanner extends StatelessWidget {
  const _EnquiryStatusBanner({
    required this.enquiry,
    required this.existingOrder,
  });

  final EnquiryItem enquiry;
  final EnquiryOrder? existingOrder;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (enquiry.status == EnquiryStatus.notFound) {
      return _StatusPanel(
        icon: Icons.sentiment_dissatisfied_outlined,
        title: s.productNotFoundTitle,
        message: enquiry.apologyMessage,
        background: const Color(0xFFFFEBEE),
        border: const Color(0xFFFFCDD2),
        iconColor: const Color(0xFFE53935),
        titleColor: const Color(0xFFB71C1C),
      );
    }

    if (enquiry.status == EnquiryStatus.searching) {
      return _StatusPanel(
        icon: Icons.manage_search_rounded,
        title: s.enquiryStatusSearchingMarket,
        message: enquiry.trackingMessage,
        background: AppColors.lavender.withValues(alpha: 0.55),
        border: AppColors.primaryPurple.withValues(alpha: 0.12),
        iconColor: AppColors.primaryPurple,
        titleColor: AppColors.primaryPurple,
      );
    }

    return _StatusPanel(
      icon: Icons.check_circle_outline_rounded,
      title: enquiry.statusLabel,
      message: existingOrder != null
          ? '${enquiry.trackingMessage}\n\n'
              '${s.orderRequestStatusColon(existingOrder!.statusLabel)}'
          : enquiry.trackingMessage,
      background: const Color(0xFFE8FAF3),
      border: AppColors.mint.withValues(alpha: 0.35),
      iconColor: const Color(0xFF2E7D32),
      titleColor: const Color(0xFF1B5E20),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({
    required this.icon,
    required this.title,
    required this.message,
    required this.background,
    required this.border,
    required this.iconColor,
    required this.titleColor,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color background;
  final Color border;
  final Color iconColor;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.body(
                    size: 14,
                    color: titleColor,
                    weight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  style: AppTheme.body(
                    size: 12.5,
                    color: AppColors.textDark,
                    height: 1.45,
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
