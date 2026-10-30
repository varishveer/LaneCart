import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';
import 'models/order_models.dart';
import 'widgets/orders_shared_widgets.dart';

class TodayEarningsScreen extends StatefulWidget {
  const TodayEarningsScreen({super.key, required this.orders});

  final List<OrderData> orders;

  @override
  State<TodayEarningsScreen> createState() => _TodayEarningsScreenState();
}

class _TodayEarningsScreenState extends State<TodayEarningsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  List<TodaySaleItem> get _todaySales {
    final fromOrders = <TodaySaleItem>[];

    for (final order in widget.orders) {
      if (!isTodayOrder(order) || !order.countsForEarnings) continue;

      for (final item in order.items) {
        fromOrders.add(
          TodaySaleItem(
            productName: item.name,
            price: item.price,
            orderId: order.id,
            soldAt: order.timeAgo,
          ),
        );
      }
    }

    if (fromOrders.isNotEmpty) return fromOrders;
    return const <TodaySaleItem>[];
  }

  int get _totalEarnings =>
      _todaySales.fold(0, (sum, item) => sum + item.price);

  String get _earningsLabel {
    if (_totalEarnings >= 1000) {
      final value = _totalEarnings / 1000;
      return '₹${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)}k';
    }
    return '₹${formatOrderPrice(_totalEarnings)}';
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

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final sales = _todaySales;
    final todayLabel = _formatTodayDate(context.s);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: OrdersSubScreenHeader(title: s.todaysSales),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: OrdersHeroCard(
                      icon: Icons.payments_rounded,
                      label: s.todayEarnings,
                      value: _earningsLabel,
                      subtitle: todayLabel,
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
                            icon: Icons.shopping_bag_outlined,
                            label: s.productsSold,
                            value: '${sales.length}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OrdersMiniStatCard(
                            icon: Icons.receipt_long_rounded,
                            label: s.ordersToday,
                            value: '${sales.map((e) => e.orderId).toSet().length}',
                            accent: AppColors.neonPurple,
                            softAccent: const Color(0xFFF0E8FF),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: Text(
                      s.productsSoldToday,
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...sales.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StaggeredEntrance(
                        controller: _entranceController,
                        index: 4 + (entry.key % 3),
                        child: PremiumSaleTile(sale: entry.value),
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

  static String _formatTodayDate(AppStrings s) {
    final now = DateTime.now();
    final months = s.monthAbbreviations;
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }
}
