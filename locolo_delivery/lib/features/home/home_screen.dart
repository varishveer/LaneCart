import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_refresh.dart';
import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/network/api_client.dart';
import '../../core/session/rider_access_controller.dart';
import '../../core/session/rider_data_refresh.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/pulse_dot.dart';
import '../../core/widgets/shared_cards.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'active_orders_screen.dart';
import 'cart_delivery_service.dart';
import 'completed_orders_screen.dart';
import 'models/delivery_order.dart';
import 'order_details_screen.dart';
import 'payment_collection_screen.dart';
import '../../core/utils/maps_launcher.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const _onlinePrefKey = 'delivery_rider_is_online';

  late final AnimationController _entranceController;
  final _access = RiderAccessController.instance;
  final _dataRefresh = RiderDataRefresh.instance;
  final _cartDelivery = CartDeliveryService();
  bool _isOnline = true;
  bool _loadingIncoming = false;
  bool _accepting = false;
  bool _offerPopupOpen = false;
  Timer? _pollTimer;

  /// Last offer ids from previous poll — popup when a new id appears.
  final Set<String> _lastSeenOfferIds = {};
  /// Offers this rider declined — never popup again this session.
  final Set<String> _dismissedOfferIds = {};
  final List<DeliveryOrder> _offerPopupQueue = [];

  List<DeliveryOrder> _newOrders = const [];
  List<DeliveryOrder> _activeOrders = const [];
  List<DeliveryOrder> _completedOrders = const [];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..forward();
    _access.addListener(_onAccessChanged);
    _dataRefresh.addListener(_onExternalRefresh);
    _bootstrap();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _access.removeListener(_onAccessChanged);
    _dataRefresh.removeListener(_onExternalRefresh);
    _entranceController.dispose();
    super.dispose();
  }

  void _onExternalRefresh() {
    if (!mounted) return;
    _loadOrdersForAccess();
  }

  List<DeliveryOrder> _dedupeOffers(
    List<DeliveryOrder> offers,
    List<DeliveryOrder> actives,
  ) {
    final activeIds = actives
        .map((order) => order.backendId)
        .where((id) => id.isNotEmpty)
        .toSet();
    return offers
        .where(
          (order) =>
              order.status == DeliveryOrderStatus.newOrder &&
              (order.backendId.isEmpty || !activeIds.contains(order.backendId)),
        )
        .toList();
  }

  void _applyOrderLists({
    required List<DeliveryOrder> offers,
    required List<DeliveryOrder> actives,
    required List<DeliveryOrder> completed,
    bool showOfferPopup = false,
  }) {
    final dedupedOffers = _dedupeOffers(offers, actives);
    setState(() {
      _newOrders = dedupedOffers;
      _activeOrders = actives;
      _completedOrders = completed;
    });
    if (showOfferPopup) {
      _maybeShowOfferPopup(dedupedOffers);
    }
  }

  String _offerKey(DeliveryOrder order) {
    if (order.backendId.isNotEmpty) return order.backendId;
    return order.id;
  }

  void _enqueueNewOffers(List<DeliveryOrder> offers) {
    final currentIds = <String>{};
    for (final order in offers) {
      final key = _offerKey(order);
      if (key.isEmpty) continue;
      currentIds.add(key);
    }

    final brandNewIds = currentIds.difference(_lastSeenOfferIds);
    _lastSeenOfferIds
      ..clear()
      ..addAll(currentIds);

    for (final order in offers) {
      final key = _offerKey(order);
      if (key.isEmpty) continue;
      if (!brandNewIds.contains(key)) continue;
      if (_dismissedOfferIds.contains(key)) continue;
      if (_offerPopupQueue.any((queued) => _offerKey(queued) == key)) {
        continue;
      }
      _offerPopupQueue.add(order);
    }
  }

  void _drainOfferPopupQueue() {
    if (!_access.isLive || !_isOnline || _offerPopupOpen || !mounted) return;
    if (_offerPopupQueue.isEmpty) return;

    final offer = _offerPopupQueue.removeAt(0);
    _offerPopupOpen = true;
    HapticFeedback.heavyImpact();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        _offerPopupOpen = false;
        return;
      }
      _showNewOrderOfferDialog(offer);
    });
  }

  void _notifyAllScreens() {
    _dataRefresh.notifyChanged();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final savedOnline = prefs.getBool(_onlinePrefKey) ?? false;
    if (!mounted) return;
    setState(() => _isOnline = savedOnline);
    await _loadOrdersForAccess();
    if (_access.isLive) {
      if (_isOnline) {
        await _syncPresence(true);
      }
      _startPolling();
    }
  }

  void _onAccessChanged() {
    if (!mounted) return;
    if (_access.isLive) {
      _restoreLivePresence();
    } else {
      _loadOrdersForAccess();
    }
  }

  Future<void> _restoreLivePresence() async {
    await _loadOrdersForAccess();
    if (!mounted || !_access.isLive) return;
    final prefs = await SharedPreferences.getInstance();
    final savedOnline = prefs.getBool(_onlinePrefKey) ?? false;
    if (savedOnline && !_isOnline) {
      await _setOnline(true);
      return;
    }
    _startPolling();
    await _pollHomeData(silent: true);
  }

  Future<void> _persistOnline(bool online) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onlinePrefKey, online);
  }

  Future<void> _syncPresence(bool online) async {
    try {
      await _cartDelivery.setOnlinePresence(online);
    } catch (_) {
      // Local toggle still works if presence API is briefly unreachable.
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(AppRefresh.interval, (_) {
      if (!_access.isLive || !mounted) return;
      _pollHomeData(silent: true);
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  /// Online = receive open offers. Offline = no incoming orders.
  Future<void> _setOnline(bool online) async {
    if (!_access.isLive) return;

    setState(() {
      _isOnline = online;
      if (!online) {
        _newOrders = [];
      }
    });
    await _persistOnline(online);
    await _syncPresence(online);

    if (online) {
      _lastSeenOfferIds.clear();
      _startPolling();
      await _pollHomeData();
    } else {
      _offerPopupQueue.clear();
      _lastSeenOfferIds.clear();
      _startPolling();
      await _pollHomeData(silent: true);
    }
  }

  Future<void> _loadOrdersForAccess() async {
    if (!_access.isLive) {
      if (!mounted) return;
      _stopPolling();
      setState(() {
        _newOrders = [];
        _activeOrders = [];
        _completedOrders = [];
        _isOnline = false;
      });
      return;
    }

    try {
      final results = await Future.wait([
        _isOnline
            ? _cartDelivery.fetchAvailableOffers()
            : Future.value(<DeliveryOrder>[]),
        _cartDelivery.fetchMyActiveOrders(),
        _cartDelivery.fetchDelivered(),
      ]);
      if (!mounted) return;
      _applyOrderLists(
        offers: results[0],
        actives: results[1],
        completed: results[2],
        showOfferPopup: true,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _activeOrders = const [];
        _completedOrders = const [];
        _newOrders = const [];
      });
      if (error is ApiException) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
          ),
        );
      }
    }
  }

  Future<void> _pollHomeData({bool silent = false}) async {
    if (!_access.isLive) return;
    if (!silent && mounted) setState(() => _loadingIncoming = true);
    try {
      final futures = <Future<List<DeliveryOrder>>>[
        _cartDelivery.fetchMyActiveOrders(),
        _cartDelivery.fetchDelivered(),
      ];
      if (_isOnline) {
        futures.insert(0, _cartDelivery.fetchAvailableOffers());
      }

      final results = await Future.wait(futures);
      if (!mounted) return;

      if (_isOnline) {
        _applyOrderLists(
          offers: results[0],
          actives: results[1],
          completed: results[2],
          showOfferPopup: true,
        );
      } else {
        _applyOrderLists(
          offers: const [],
          actives: results[0],
          completed: results[1],
        );
      }
    } catch (error) {
      if (!silent && mounted && error is ApiException) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
          ),
        );
      }
    } finally {
      if (mounted && !silent) setState(() => _loadingIncoming = false);
    }
  }

  void _maybeShowOfferPopup(List<DeliveryOrder> offers) {
    _enqueueNewOffers(offers);
    _drainOfferPopupQueue();
  }

  Future<void> _showNewOrderOfferDialog(DeliveryOrder order) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'New delivery request',
                style: AppTheme.headingSerif(
                  size: 22,
                  color: AppColors.primaryPurple,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                order.id,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.neonPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.shopName,
                style: AppTheme.body(
                  size: 16,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Pickup: ${order.pickupArea.isNotEmpty ? order.pickupArea : order.vendorAddress}',
                style: AppTheme.body(size: 13, color: AppColors.textGray),
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: () {
                  final dest = order.customerAddress.trim().isNotEmpty
                      ? order.customerAddress
                      : order.dropArea;
                  if (dest.trim().isNotEmpty) {
                    MapsLauncher.open(address: dest);
                  }
                },
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AppColors.textGray,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Drop: ${order.dropArea.isNotEmpty ? order.dropArea : order.customerAddress}',
                          style: AppTheme.body(size: 13, color: AppColors.textGray).copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.textGray.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${order.itemsLabel}  ·  ${order.amountLabel}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: PremiumButton(
                    label: context.s.reject,
                    size: PremiumButtonSize.compact,
                    expanded: true,
                    showArrow: false,
                    outlined: true,
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _rejectOrder(order);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PremiumButton(
                    label: context.s.accept,
                    size: PremiumButtonSize.compact,
                    expanded: true,
                    showArrow: false,
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      _acceptOrder(order);
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    _offerPopupOpen = false;
    if (!mounted) return;
    _drainOfferPopupQueue();
  }

  void _openActiveOrders() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ActiveOrdersScreen(orders: List.of(_activeOrders)),
      ),
    );
  }

  void _openCompletedOrders() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CompletedOrdersScreen(orders: List.of(_completedOrders)),
      ),
    );
  }

  Future<void> _acceptOrder(DeliveryOrder order) async {
    if (_accepting) return;

    if (order.backendId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.invalidOrder),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
      return;
    }

    setState(() => _accepting = true);
    try {
      final accepted = await _cartDelivery.acceptOrder(order.backendId);
      if (!mounted) return;
      setState(() {
        _newOrders =
            _newOrders.where((item) => item.backendId != order.backendId).toList();
        _activeOrders = [
          accepted,
          ..._activeOrders.where((item) => item.backendId != accepted.backendId),
        ];
      });
      _offerPopupQueue.removeWhere(
        (queued) => _offerKey(queued) == _offerKey(accepted),
      );
      _notifyAllScreens();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${accepted.id} · ${context.s.orderAssigned}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
      // Trip auto-start: open order details right after accept.
      await _openOrderDetails(accepted);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
      await _pollHomeData(silent: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.couldNotAccept),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
    } finally {
      if (mounted) setState(() => _accepting = false);
    }
  }

  Future<void> _rejectOrder(DeliveryOrder order) async {
    final key = _offerKey(order);
    if (key.isNotEmpty) {
      _dismissedOfferIds.add(key);
      _offerPopupQueue.removeWhere((queued) => _offerKey(queued) == key);
    }
    setState(() {
      _newOrders =
          _newOrders.where((item) => item.backendId != order.backendId).toList();
    });
    if (order.backendId.isEmpty) return;
    try {
      await _cartDelivery.rejectOrder(order.backendId);
    } catch (_) {
      // Keep UI hide; next poll will restore if reject failed.
      await _pollHomeData(silent: true);
    }
  }

  Future<void> _openOrderDetails(DeliveryOrder order) async {
    final DeliveryOrder? updated;
    if (order.needsDoorPayment) {
      updated = await Navigator.of(context).push<DeliveryOrder>(
        MaterialPageRoute(
          builder: (_) => PaymentCollectionScreen(order: order),
        ),
      );
    } else {
      updated = await Navigator.of(context).push<DeliveryOrder>(
        MaterialPageRoute(
          builder: (_) => OrderDetailsScreen(order: order),
        ),
      );
    }
    if (!mounted || updated == null) return;
    final next = updated;

    setState(() {
      final done = next.status == DeliveryOrderStatus.completed &&
          !next.needsDoorPayment;
      final cancelled = next.status == DeliveryOrderStatus.cancelled;
      if (done || cancelled) {
        _activeOrders = _activeOrders
            .where((item) => item.backendId != next.backendId)
            .toList();
        if (done) {
          _completedOrders = [
            next,
            ..._completedOrders
                .where((item) => item.backendId != next.backendId),
          ];
        }
      } else {
        _activeOrders = _activeOrders
            .map(
              (item) => item.backendId == next.backendId ? next : item,
            )
            .toList();
      }
    });
    _notifyAllScreens();
    await _pollHomeData(silent: true);
  }

  String get _emptyOrdersMessage {
    final s = context.s;
    if (_access.isPreview) {
      return s.previewModeHome;
    }
    if (!_isOnline) {
      return s.offlineHint;
    }
    if (_loadingIncoming) {
      return s.checkingOrders;
    }
    return s.noOpenRequests;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final isPreview = _access.isPreview;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        StaggeredEntrance(
          controller: _entranceController,
          index: 0,
          child: const ScreenHeaderCard(
            title: AppBrand.partnerName,
            icon: Icons.delivery_dining_rounded,
          ),
        ),
        if (isPreview) ...[
          const SizedBox(height: 14),
          StaggeredEntrance(
            controller: _entranceController,
            index: 0,
            child: const _PendingApprovalBanner(),
          ),
        ],
        const SizedBox(height: 14),
        StaggeredEntrance(
          controller: _entranceController,
          index: 1,
          child: _OnlineToggleCard(
            isOnline: _isOnline,
            onChanged: isPreview ? null : _setOnline,
          ),
        ),
        const SizedBox(height: 14),
        StaggeredEntrance(
          controller: _entranceController,
          index: 2,
          child: Row(
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.local_shipping_outlined,
                  label: s.activeOrders,
                  value: '${_activeOrders.length}',
                  caption: s.today,
                  onTap: _openActiveOrders,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  icon: Icons.check_circle_outline_rounded,
                  label: s.completedOrders,
                  value: '${_completedOrders.length}',
                  caption: s.today,
                  accent: AppColors.neonPurple,
                  softAccent: const Color(0xFFE8F9FF),
                  onTap: _openCompletedOrders,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        StaggeredEntrance(
          controller: _entranceController,
          index: 3,
          child: SectionTitle(
            title: s.newOrdersToDeliver,
            subtitle: _isOnline
                ? s.acceptOrRejectIncoming
                : s.turnOnlineToReceive,
          ),
        ),
        const SizedBox(height: 12),
        if (_newOrders.isEmpty)
          StaggeredEntrance(
            controller: _entranceController,
            index: 4,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.primaryPurple.withValues(alpha: 0.08),
                ),
              ),
              child: Text(
                _emptyOrdersMessage,
                textAlign: TextAlign.center,
                style: AppTheme.body(size: 14, color: AppColors.textGray),
              ),
            ),
          )
        else
          ...List.generate(_newOrders.length, (index) {
            final order = _newOrders[index];
            return StaggeredEntrance(
              controller: _entranceController,
              index: 4 + index,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: index == _newOrders.length - 1 ? 0 : 12,
                ),
                child: _NewOrderCard(
                  order: order,
                  onAccept: () => _acceptOrder(order),
                  onReject: () => _rejectOrder(order),
                  onViewDetails: () => _openOrderDetails(order),
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _OnlineToggleCard extends StatelessWidget {
  const _OnlineToggleCard({
    required this.isOnline,
    required this.onChanged,
  });

  final bool isOnline;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isOnline
              ? const [Color(0xFFE8FFF6), AppColors.white]
              : [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isOnline
              ? AppColors.mint.withValues(alpha: 0.35)
              : AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: (isOnline ? AppColors.mint : AppColors.primaryPurple)
                .withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isOnline
                    ? const [AppColors.mint, AppColors.neonPurple]
                    : [
                        AppColors.borderGray,
                        AppColors.textGray.withValues(alpha: 0.35),
                      ],
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: isOnline
                  ? [
                      BoxShadow(
                        color: AppColors.mint.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              color: AppColors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PulseDot(active: isOnline, color: AppColors.mint, size: 8),
                    const SizedBox(width: 8),
                    Text(
                      isOnline ? context.s.onlineLabel : context.s.offlineLabel,
                      style: AppTheme.body(
                        size: 16,
                        color: AppColors.textDark,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isOnline
                      ? context.s.readyForRequests
                      : context.s.willNotGetOrders,
                  style: AppTheme.body(size: 11, color: AppColors.textGray),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: isOnline,
            activeThumbColor: AppColors.white,
            activeTrackColor: AppColors.primaryPurple,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _PendingApprovalBanner extends StatelessWidget {
  const _PendingApprovalBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6E8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8C98A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.hourglass_top_rounded,
            color: Color(0xFF9A6B16),
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Waiting for admin approval',
                  style: AppTheme.body(
                    size: 14,
                    color: const Color(0xFF7A5410),
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You can explore the full app. Orders and earnings stay empty until Lane Cart approves your account.',
                  style: AppTheme.body(
                    size: 12,
                    color: const Color(0xFF9A6B16),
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

class _NewOrderCard extends StatelessWidget {
  const _NewOrderCard({
    required this.order,
    required this.onAccept,
    required this.onReject,
    required this.onViewDetails,
  });

  final DeliveryOrder order;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final isActive = order.status == DeliveryOrderStatus.accepted ||
        order.status == DeliveryOrderStatus.picked ||
        order.needsDoorPayment;
    final statusChip = switch (order.status) {
      DeliveryOrderStatus.picked => s.pickedStatus,
      DeliveryOrderStatus.accepted => s.acceptedStatus,
      DeliveryOrderStatus.completed =>
        order.needsDoorPayment ? s.collectPayment : s.delivered,
      DeliveryOrderStatus.newOrder => s.newRequestStatus,
      DeliveryOrderStatus.cancelled => s.cancelled,
    };

    final detailLabel =
        order.needsDoorPayment ? s.collectPayment : s.viewDetails;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, Color(0xFFF2F8FF)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                order.id,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: isActive
                      ? LinearGradient(
                          colors: [
                            AppColors.mint.withValues(alpha: 0.18),
                            AppColors.mint.withValues(alpha: 0.08),
                          ],
                        )
                      : LinearGradient(
                          colors: [
                            AppColors.neonPurple.withValues(alpha: 0.16),
                            AppColors.primaryPurple.withValues(alpha: 0.08),
                          ],
                        ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusChip,
                  style: AppTheme.body(
                    size: 11,
                    color: isActive ? AppColors.mint : AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            order.shopName,
            style: AppTheme.headingSerif(
              size: 19,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.neonPurple,
                    ),
                  ),
                  Container(
                    width: 2,
                    height: 18,
                    color: AppColors.borderGray,
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.pickupArea,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textDark,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      order.dropArea,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textDark,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              AppTheme.numberText(
                order.amountLabel,
                size: 18,
                color: AppColors.primaryPurple,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            order.itemsLabel,
            style: AppTheme.body(size: 12, color: AppColors.textGray),
          ),
          const SizedBox(height: 14),
          if (!isActive)
            Row(
              children: [
                Expanded(
                  child: PremiumButton(
                    label: context.s.reject,
                    size: PremiumButtonSize.compact,
                    expanded: true,
                    showArrow: false,
                    outlined: true,
                    onPressed: onReject,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PremiumButton(
                    label: context.s.accept,
                    size: PremiumButtonSize.compact,
                    expanded: true,
                    showArrow: false,
                    onPressed: onAccept,
                  ),
                ),
              ],
            )
          else
            PremiumButton(
              label: detailLabel,
              size: PremiumButtonSize.compact,
              expanded: true,
              showArrow: true,
              onPressed: onViewDetails,
            ),
        ],
      ),
    );
  }
}
