import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../home/home_service.dart';
import '../profile/models/vendor_billing.dart';
import 'models/order_models.dart';
import 'order_details_screen.dart';
import 'order_service.dart';
import 'total_orders_screen.dart';
import 'today_earnings_screen.dart';
import 'widgets/orders_blocked_banner.dart';
import 'widgets/orders_shared_widgets.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => OrdersScreenState();
}

class OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _orderService = OrderService();
  final _homeService = HomeService();
  Timer? _pollTimer;
  String _selectedTab = 'New';
  String _shopName = 'Your Shop';
  List<OrderData> _orders = [];
  OrderStats? _stats;
  VendorBillingState _billing = const VendorBillingState();
  bool _loading = true;
  String? _error;
  bool _updating = false;

  int get _newCount =>
      _stats?.counts['new'] ??
      _orders.where((o) => o.status == OrderStatus.newOrder).length;
  int get _preparingCount =>
      _stats?.counts['preparing'] ??
      _orders.where((o) => o.status == OrderStatus.preparing).length;
  int get _readyCount {
    if (_stats != null) {
      return (_stats!.counts['ready'] ?? 0) +
          (_stats!.counts['out_for_delivery'] ?? 0);
    }
    return _orders
        .where((o) =>
            o.status == OrderStatus.ready ||
            o.status == OrderStatus.outForDelivery)
        .length;
  }
  int get _deliveredCount =>
      _stats?.counts['delivered'] ??
      _orders.where((o) => o.status == OrderStatus.delivered).length;
  int get _issuesCount =>
      _stats?.counts['issues'] ??
      _orders.where((o) => o.isIssue).length;

  static const _tabKeys = ['New', 'Preparing', 'Ready', 'Delivered', 'Issues'];

  List<String> _tabFilters(AppStrings s) => [
        '${s.newOrders} ($_newCount)',
        '${s.preparing} ($_preparingCount)',
        '${s.ready} ($_readyCount)',
        '${s.delivered} ($_deliveredCount)',
        '${s.issues} ($_issuesCount)',
      ];

  int get _todayEarnings =>
      _stats?.todayEarnings ??
      _orders
          .where((o) => isTodayOrder(o) && o.countsForEarnings)
          .fold(0, (sum, order) => sum + order.total);

  int get _totalOrdersCount => _stats?.totalOrders ?? _orders.length;

  List<OrderData> get _filteredOrders {
    return switch (_selectedTab) {
      'Preparing' =>
        _orders.where((o) => o.status == OrderStatus.preparing).toList(),
      'Ready' => _orders
          .where((o) =>
              o.status == OrderStatus.ready ||
              o.status == OrderStatus.outForDelivery)
          .toList(),
      'Delivered' =>
        _orders.where((o) => o.status == OrderStatus.delivered).toList(),
      'Issues' => _orders.where((o) => o.isIssue).toList(),
      _ => _orders.where((o) => o.status == OrderStatus.newOrder).toList(),
    };
  }

  Future<void> reload({bool silent = false}) => _loadOrders(silent: silent);

  Future<void> _loadOrders({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = _orders.isEmpty;
        _error = null;
      });
    }

    try {
      final results = await Future.wait([
        _orderService.fetchOrders(),
        _homeService.fetchHome(),
      ]);
      if (!mounted) return;
      final payload = results[0] as OrdersPayload;
      final homeData = results[1] as Map<String, dynamic>;
      final shop = homeData['shop'] as Map<String, dynamic>? ?? {};
      final billingRaw = homeData['billing'] as Map<String, dynamic>?;
      setState(() {
        _orders = payload.orders;
        _stats = payload.stats;
        _shopName = shop['shopName']?.toString() ??
            AppStrings(LocaleController.instance.language).yourShop;
        _billing = VendorBillingState.fromJson(billingRaw);
        _loading = false;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent || _orders.isEmpty) _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!silent || _orders.isEmpty) {
          _error = AppStrings(LocaleController.instance.language).failedLoadOrders;
        }
      });
    }
  }

  void _replaceOrder(OrderData updatedOrder) {
    final index = _orders.indexWhere((o) => o.backendId == updatedOrder.backendId);
    if (index == -1) {
      setState(() => _orders = [updatedOrder, ..._orders]);
      return;
    }
    setState(() => _orders[index] = updatedOrder);
  }

  Future<void> _openTodayEarnings() async {
    await Navigator.of(context).push<void>(
      SmoothPageRoute(page: TodayEarningsScreen(orders: _orders)),
    );
  }

  Future<void> _openTotalOrders() async {
    await Navigator.of(context).push<void>(
      SmoothPageRoute(page: TotalOrdersScreen(orders: _orders)),
    );
    if (mounted) await reload(silent: true);
  }

  Future<void> _openOrderDetails(OrderData order) async {
    final updatedOrder = await Navigator.of(context).push<OrderData>(
      SmoothPageRoute(page: OrderDetailsScreen(order: order)),
    );

    if (updatedOrder == null || !mounted) return;

    final previousStatus =
        _orders.firstWhere((o) => o.backendId == updatedOrder.backendId,
            orElse: () => order).status;

    _replaceOrder(updatedOrder);
    if (previousStatus == OrderStatus.newOrder &&
        updatedOrder.status == OrderStatus.preparing) {
      setState(() => _selectedTab = 'Preparing');
    } else if (updatedOrder.isIssue) {
      setState(() => _selectedTab = 'Issues');
    } else if (updatedOrder.status == OrderStatus.delivered) {
      setState(() => _selectedTab = 'Delivered');
    } else if (updatedOrder.status == OrderStatus.outForDelivery) {
      setState(() => _selectedTab = 'Ready');
    }
    await reload(silent: true);
  }

  Future<void> _markAsPreparing(OrderData order) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      final updated = await _orderService.updateOrderStatus(
        orderId: order.backendId,
        status: OrderStatus.preparing,
        isCustomerCart: order.isCustomerCart,
      );
      if (!mounted) return;
      _replaceOrder(updated);
      setState(() {
        _selectedTab = 'Preparing';
        _updating = false;
      });
      _showSnack(context.s.orderMovedToPreparing(order.id));
      await reload(silent: true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(context.s.failedUpdateOrder);
    }
  }

  Future<void> _markAsReady(OrderData order) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      final updated = await _orderService.updateOrderStatus(
        orderId: order.backendId,
        status: OrderStatus.ready,
        isCustomerCart: order.isCustomerCart,
      );
      if (!mounted) return;
      _replaceOrder(updated);
      setState(() {
        _selectedTab = 'Ready';
        _updating = false;
      });
      _showSnack(context.s.orderMovedToReady(order.id));
      await reload(silent: true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(context.s.failedUpdateOrder);
    }
  }

  Future<void> _handToDelivery(OrderData order) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      final updated = await _orderService.updateOrderStatus(
        orderId: order.backendId,
        status: OrderStatus.outForDelivery,
        isCustomerCart: order.isCustomerCart,
      );
      if (!mounted) return;
      _replaceOrder(updated);
      setState(() {
        _selectedTab = 'Ready';
        _updating = false;
      });
      _showSnack(context.s.orderHandedToDelivery(order.id));
      await reload(silent: true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(context.s.failedUpdateOrder);
    }
  }

  Future<void> _approveReturn(OrderData order) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      final updated = await _orderService.updateOrderStatus(
        orderId: order.backendId,
        status: OrderStatus.returned,
        isCustomerCart: order.isCustomerCart,
      );
      if (!mounted) return;
      _replaceOrder(updated);
      setState(() {
        _selectedTab = 'Issues';
        _updating = false;
      });
      _showSnack(context.s.orderMarkedReturned(order.id));
      await reload(silent: true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(context.s.failedUpdateOrder);
    }
  }

  Future<void> _approveExchange(OrderData order) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      final updated = await _orderService.updateOrderStatus(
        orderId: order.backendId,
        status: OrderStatus.exchanged,
        isCustomerCart: order.isCustomerCart,
      );
      if (!mounted) return;
      _replaceOrder(updated);
      setState(() {
        _selectedTab = 'Issues';
        _updating = false;
      });
      _showSnack(context.s.orderMarkedExchanged(order.id));
      await reload(silent: true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _updating = false);
      _showSnack(context.s.failedUpdateOrder);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
        backgroundColor: AppColors.primaryPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _loadOrders();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _loadOrders(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primaryPurple),
        ),
      );
    }

    if (_error != null) {
      return SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                TextButton(onPressed: _loadOrders, child: Text(context.s.retry)),
              ],
            ),
          ),
        ),
      );
    }

    final s = context.s;
    final tabFilters = _tabFilters(s);
    final orders = _filteredOrders;
    final selectedTabLabel =
        tabFilters[_tabKeys.indexOf(_selectedTab).clamp(0, _tabKeys.length - 1)];

    return SafeArea(
      top: false,
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primaryPurple,
        onRefresh: _loadOrders,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 0,
                    child: _OrdersHeader(shopName: _shopName),
                  ),
                  if (_billing.ordersBlocked) ...[
                    const SizedBox(height: 12),
                    OrdersBlockedBanner(billing: _billing),
                  ],
                  const SizedBox(height: 16),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: _OrdersIntroCard(s: s),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 2,
                    child: _OrdersStatsRow(
                      s: s,
                      totalOrders: _totalOrdersCount,
                      todayEarnings: _todayEarnings,
                      onTotalOrdersTap: _openTotalOrders,
                      onTodayTap: _openTodayEarnings,
                    ),
                  ),
                  const SizedBox(height: 16),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: OrderFilterChips(
                      filters: tabFilters,
                      selected: selectedTabLabel,
                      onSelected: (tab) {
                        final index = tabFilters.indexOf(tab);
                        if (index >= 0) {
                          setState(() => _selectedTab = _tabKeys[index]);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          if (orders.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  s.noOrdersInSection,
                  style: AppTheme.body(size: 14, color: AppColors.textGray),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverList.separated(
                itemCount: orders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return StaggeredEntrance(
                    controller: _entranceController,
                    index: 4 + (index % 2),
                    child: PremiumOrderCard(
                      order: orders[index],
                      onViewDetails: () => _openOrderDetails(orders[index]),
                      onMarkAsPreparing: () => _markAsPreparing(orders[index]),
                      onMarkAsReady: () => _markAsReady(orders[index]),
                      onHandToDelivery: () => _handToDelivery(orders[index]),
                      onApproveReturn: () => _approveReturn(orders[index]),
                      onApproveExchange: () => _approveExchange(orders[index]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersHeader extends StatelessWidget {
  const _OrdersHeader({required this.shopName});

  final String shopName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryPurple, AppColors.neonPurple],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              size: 17,
              color: AppColors.yellow,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              shopName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.headingSerif(
                size: 18,
                color: AppColors.primaryPurple,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrdersIntroCard extends StatelessWidget {
  const _OrdersIntroCard({required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.shopOrders,
            style: AppTheme.headingSerif(
              size: 24,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s.manageOrdersSubtitle,
            style: AppTheme.body(size: 13, color: AppColors.textGray, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _OrdersStatsRow extends StatelessWidget {
  const _OrdersStatsRow({
    required this.s,
    required this.totalOrders,
    required this.todayEarnings,
    required this.onTotalOrdersTap,
    required this.onTodayTap,
  });

  final AppStrings s;
  final int totalOrders;
  final int todayEarnings;
  final VoidCallback onTotalOrdersTap;
  final VoidCallback onTodayTap;

  String get _ordersLabel => totalOrders.toString();

  String get _earningsLabel {
    if (todayEarnings >= 1000) {
      final value = todayEarnings / 1000;
      final text = value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
      return '₹${text}k';
    }
    return '₹${formatOrderPrice(todayEarnings)}';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.receipt_long_rounded,
            accent: AppColors.primaryPurple,
            softAccent: AppColors.lavender,
            label: s.totalOrders,
            value: _ordersLabel,
            caption: s.allTime,
            onTap: onTotalOrdersTap,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.payments_rounded,
            accent: AppColors.neonPurple,
            softAccent: const Color(0xFFF0E8FF),
            label: s.todaysSales,
            value: _earningsLabel,
            caption: s.today,
            onTap: onTodayTap,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.accent,
    required this.softAccent,
    required this.label,
    required this.value,
    required this.caption,
    required this.onTap,
  });

  final IconData icon;
  final Color accent;
  final Color softAccent;
  final String label;
  final String value;
  final String caption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: accent.withValues(alpha: 0.1),
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.1),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [softAccent, accent.withValues(alpha: 0.14)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, size: 20, color: accent),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: softAccent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      caption,
                      style: AppTheme.body(
                        size: 9,
                        color: accent,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                label,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.textGray,
                  weight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              AppTheme.numberText(
                value,
                size: 24,
                color: AppColors.primaryPurple,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
