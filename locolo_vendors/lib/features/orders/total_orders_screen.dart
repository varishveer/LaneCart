import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';
import 'models/order_models.dart';
import 'order_details_screen.dart';
import 'widgets/orders_shared_widgets.dart';

class TotalOrdersScreen extends StatefulWidget {
  const TotalOrdersScreen({super.key, required this.orders});

  final List<OrderData> orders;

  @override
  State<TotalOrdersScreen> createState() => _TotalOrdersScreenState();
}

class _TotalOrdersScreenState extends State<TotalOrdersScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  String _selectedFilter = 'All';

  static const _filterKeys = [
    'All',
    'New',
    'Preparing',
    'Ready',
    'Delivered',
    'Issues',
  ];

  List<String> _filters(AppStrings s) => [
        s.filterAll,
        s.newOrders,
        s.preparing,
        s.ready,
        s.delivered,
        s.issues,
      ];

  List<OrderData> get _allOrders => widget.orders;

  List<OrderData> get _filteredOrders {
    return switch (_selectedFilter) {
      'New' => _allOrders.where((o) => o.status == OrderStatus.newOrder).toList(),
      'Preparing' =>
        _allOrders.where((o) => o.status == OrderStatus.preparing).toList(),
      'Ready' => _allOrders.where((o) => o.status == OrderStatus.ready).toList(),
      'Delivered' =>
        _allOrders.where((o) => o.status == OrderStatus.delivered).toList(),
      'Issues' => _allOrders.where((o) => o.isIssue).toList(),
      _ => _allOrders,
    };
  }

  int get _newCount =>
      _allOrders.where((o) => o.status == OrderStatus.newOrder).length;
  int get _preparingCount =>
      _allOrders.where((o) => o.status == OrderStatus.preparing).length;
  int get _readyCount =>
      _allOrders.where((o) => o.status == OrderStatus.ready).length;
  int get _deliveredCount =>
      _allOrders.where((o) => o.status == OrderStatus.delivered).length;
  int get _issuesCount => _allOrders.where((o) => o.isIssue).length;

  String get _totalOrdersLabel {
    final count = _allOrders.where((o) => o.status != OrderStatus.cancelled).length;
    if (count >= 1000) {
      final value = count / 1000;
      return '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)}k';
    }
    return count.toString();
  }

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _openOrderDetails(OrderData order) async {
    final updatedOrder = await Navigator.of(context).push<OrderData>(
      SmoothPageRoute(page: OrderDetailsScreen(order: order)),
    );

    if (updatedOrder == null || !mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final filters = _filters(s);
    final orders = _filteredOrders;
    final selectedFilterLabel = filters[
        _filterKeys.indexOf(_selectedFilter).clamp(0, _filterKeys.length - 1)];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: OrdersSubScreenHeader(title: s.totalOrders),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: OrdersHeroCard(
                      icon: Icons.receipt_long_rounded,
                      label: s.allTimeOrders,
                      value: _totalOrdersLabel,
                      subtitle: s.ordersReceivedSubtitle,
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 2,
                    child: Row(
                      children: [
                        Expanded(
                          child: OrdersMiniStatCard(
                            icon: Icons.fiber_new_rounded,
                            label: s.newOrders,
                            value: '$_newCount',
                            accent: AppColors.yellow,
                            softAccent: const Color(0xFFFFF8E1),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OrdersMiniStatCard(
                            icon: Icons.restaurant_rounded,
                            label: s.preparing,
                            value: '$_preparingCount',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: Row(
                      children: [
                        Expanded(
                          child: OrdersMiniStatCard(
                            icon: Icons.check_circle_outline_rounded,
                            label: s.ready,
                            value: '$_readyCount',
                            accent: AppColors.neonPurple,
                            softAccent: const Color(0xFFF0E8FF),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OrdersMiniStatCard(
                            icon: Icons.local_shipping_outlined,
                            label: s.delivered,
                            value: '$_deliveredCount',
                            accent: AppColors.textGray,
                            softAccent: const Color(0xFFF3F3F6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: OrdersMiniStatCard(
                      icon: Icons.report_gmailerrorred_outlined,
                      label: s.issues,
                      value: '$_issuesCount',
                      accent: const Color(0xFFD32F2F),
                      softAccent: const Color(0xFFFFEBEE),
                    ),
                  ),
                  const SizedBox(height: 16),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 5,
                    child: OrderFilterChips(
                      filters: filters,
                      selected: selectedFilterLabel,
                      onSelected: (filter) {
                        final index = filters.indexOf(filter);
                        if (index >= 0) {
                          setState(() => _selectedFilter = _filterKeys[index]);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 6,
                    child: Text(
                      s.recentOrders,
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (orders.isEmpty)
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 7,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.primaryPurple.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            s.noOrdersInFilter,
                            style: AppTheme.body(size: 14, color: AppColors.textGray),
                          ),
                        ),
                      ),
                    )
                  else
                    ...orders.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: StaggeredEntrance(
                          controller: _entranceController,
                          index: 7 + (entry.key % 3),
                          child: PremiumOrderListTile(
                            order: entry.value,
                            onTap: () => _openOrderDetails(entry.value),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
