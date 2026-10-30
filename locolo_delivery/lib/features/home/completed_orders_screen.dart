import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/session/rider_data_refresh.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_back_button.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'cart_delivery_service.dart';
import 'models/delivery_order.dart';
import 'order_details_screen.dart';

class CompletedOrdersScreen extends StatefulWidget {
  const CompletedOrdersScreen({super.key, required this.orders});

  final List<DeliveryOrder> orders;

  @override
  State<CompletedOrdersScreen> createState() => _CompletedOrdersScreenState();
}

class _CompletedOrdersScreenState extends State<CompletedOrdersScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _cartDelivery = CartDeliveryService();
  late List<DeliveryOrder> _orders;

  @override
  void initState() {
    super.initState();
    _orders = List.of(widget.orders);
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      final next = await _cartDelivery.fetchDelivered();
      if (!mounted) return;
      setState(() => _orders = next);
      RiderDataRefresh.instance.notifyChanged();
    } catch (_) {}
  }

  Future<void> _openDetails(DeliveryOrder order) async {
    await Navigator.of(context).push<DeliveryOrder>(
      MaterialPageRoute(
        builder: (_) => OrderDetailsScreen(order: order),
      ),
    );
    if (!mounted) return;
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;

    return Scaffold(
      backgroundColor: AppColors.shellBg,
      body: SafeArea(
        child: Column(
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderGray, width: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    const PremiumBackButton(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.completedOrders,
                        style: AppTheme.headingSerif(
                          size: 20,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _reload,
                child: _orders.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * 0.35,
                          ),
                          Center(
                            child: Text(
                              s.noCompletedOrders,
                              style: AppTheme.body(
                                size: 14,
                                color: AppColors.textGray,
                              ),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        itemCount: _orders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final order = _orders[index];
                          return StaggeredEntrance(
                            controller: _entranceController,
                            index: index + 1,
                            child: _CompletedOrderCard(
                              order: order,
                              onViewDetails: () => _openDetails(order),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompletedOrderCard extends StatelessWidget {
  const _CompletedOrderCard({
    required this.order,
    required this.onViewDetails,
  });

  final DeliveryOrder order;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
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
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  s.delivered,
                  style: AppTheme.body(
                    size: 11,
                    color: AppColors.mint,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            order.shopName,
            style: AppTheme.headingSerif(
              size: 18,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${order.pickupArea} → ${order.dropArea}',
            style: AppTheme.body(size: 13, color: AppColors.textGray),
          ),
          const SizedBox(height: 4),
          Text(
            order.amountLabel,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          PremiumButton(
            label: s.viewDetails,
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
