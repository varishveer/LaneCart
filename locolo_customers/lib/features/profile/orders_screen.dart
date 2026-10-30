import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/enquiry/enquiry_order_store.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/orders/local_order_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import 'order_tracking_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  @override
  void initState() {
    super.initState();
    LocalOrderStore.instance.refreshFromBackend();
    EnquiryOrderStore.instance.refreshFromBackend();
  }

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  String _formatDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }

  Future<void> _refresh() async {
    await Future.wait([
      LocalOrderStore.instance.refreshFromBackend(),
      EnquiryOrderStore.instance.refreshFromBackend(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final catalogStore = LocalOrderStore.instance;
    final enquiryStore = EnquiryOrderStore.instance;

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                child: Row(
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
                        s.myOrders,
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
                child: ListenableBuilder(
                  listenable: Listenable.merge([catalogStore, enquiryStore]),
                  builder: (context, _) {
                    final catalog = catalogStore.orders;
                    final enquiry = enquiryStore.orders;
                    final isEmpty = catalog.isEmpty && enquiry.isEmpty;

                    if (isEmpty) {
                      return RefreshIndicator(
                        color: AppColors.primaryPurple,
                        onRefresh: _refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 140),
                            _EmptyOrders(),
                          ],
                        ),
                      );
                    }

                    return RefreshIndicator(
                      color: AppColors.primaryPurple,
                      onRefresh: _refresh,
                      child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        if (catalog.isNotEmpty) ...[
                          Text(
                            s.laneCartOrdersTitle,
                            style: AppTheme.headingSerif(
                              size: 18,
                              color: AppColors.primaryPurple,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.productsOrderedFromHomeExplore,
                            style: AppTheme.body(size: 12),
                          ),
                          const SizedBox(height: 12),
                          for (final order in catalog) ...[
                            _CatalogOrderCard(
                              order: order,
                              formatPrice: _formatPrice,
                              formatDate: _formatDate,
                              onTap: () => OrderTrackingScreen.open(
                                context,
                                orderId: order.id,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 10),
                        ],
                        if (enquiry.isNotEmpty) ...[
                          Text(
                            s.enquiryOrders,
                            style: AppTheme.headingSerif(
                              size: 18,
                              color: AppColors.primaryPurple,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.ordersFromMatchedEnquiries,
                            style: AppTheme.body(size: 12),
                          ),
                          const SizedBox(height: 12),
                          for (final order in enquiry) ...[
                            _EnquiryOrderCard(
                              order: order,
                              formatPrice: _formatPrice,
                              formatDate: _formatDate,
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                        const SizedBox(height: 8),
                        Text(
                          s.nextDayDeliveryMarket(AppBrand.market),
                          textAlign: TextAlign.center,
                          style: AppTheme.body(size: 11),
                        ),
                      ],
                    ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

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
                Icons.receipt_long_outlined,
                size: 34,
                color: AppColors.primaryPurple.withValues(alpha: 0.55),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.noOrdersYet,
              style: AppTheme.body(
                size: 16,
                color: AppColors.textDark,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.noOrdersHint,
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogOrderCard extends StatelessWidget {
  const _CatalogOrderCard({
    required this.order,
    required this.formatPrice,
    required this.formatDate,
    required this.onTap,
  });

  final LocalOrder order;
  final String Function(int) formatPrice;
  final String Function(DateTime) formatDate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final first = order.lines.isNotEmpty ? order.lines.first : null;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
      padding: const EdgeInsets.all(14),
      decoration: AppSurfaces.card(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.id,
                  style: AppTheme.body(
                    size: 14,
                    color: AppColors.textDark,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.lavender,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  order.statusLabel,
                  style: AppTheme.body(
                    size: 10,
                    color: AppColors.neonPurple,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (order.isCancelled && order.cancelReason.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              context.s.adminCancelNote(order.cancelReason.trim()),
              style: AppTheme.body(size: 11.5, height: 1.35),
            ),
          ] else if (order.isPaymentPending) ...[
            const SizedBox(height: 8),
            Text(
              context.s.paymentVerificationPending,
              style: AppTheme.body(size: 11.5, height: 1.35),
            ),
          ] else if (order.isPaymentVerified) ...[
            const SizedBox(height: 8),
            Text(
              context.s.paidViaUpi,
              style: AppTheme.body(
                size: 11.5,
                height: 1.35,
                color: AppColors.mint,
                weight: FontWeight.w700,
              ),
            ),
          ] else if (order.paymentMethod == 'cod') ...[
            const SizedBox(height: 8),
            Text(
              context.s.cashOnDelivery,
              style: AppTheme.body(size: 11.5, height: 1.35),
            ),
          ],
          const SizedBox(height: 10),
          if (first != null)
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: first.imageUrl != null
                        ? AppNetworkImage(
                            url: first.imageUrl!,
                            cacheWidth: 200,
                            cacheHeight: 200,
                            fit: BoxFit.cover,
                            errorWidget: ColoredBox(
                              color: AppColors.lavender,
                              child: Icon(
                                Icons.shopping_bag_outlined,
                                color: AppColors.primaryPurple
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                          )
                        : ColoredBox(
                            color: AppColors.lavender,
                            child: Icon(
                              Icons.shopping_bag_outlined,
                              color: AppColors.primaryPurple
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        first.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          size: 13.5,
                          color: AppColors.textDark,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.s.itemsCount(order.itemCount) +
                            (order.lines.length > 1
                                ? ' ${context.s.moreLinesSuffix(order.lines.length - 1)}'
                                : ''),
                        style: AppTheme.body(size: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.s.viewOrderTracking,
                        style: AppTheme.body(
                          size: 11.5,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                formatDate(order.placedAt),
                style: AppTheme.body(size: 12),
              ),
              const Spacer(),
              AppTheme.numberText(
                '₹${formatPrice(order.displayTotal)}',
                size: 15,
                color: AppColors.primaryPurple,
              ),
            ],
          ),
        ],
      ),
        ),
      ),
    );
  }
}

class _EnquiryOrderCard extends StatelessWidget {
  const _EnquiryOrderCard({
    required this.order,
    required this.formatPrice,
    required this.formatDate,
  });

  final EnquiryOrder order;
  final String Function(int) formatPrice;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        order.photoPath != null && order.photoPath!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppSurfaces.card(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.id,
                  style: AppTheme.body(
                    size: 14,
                    color: AppColors.textDark,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8FAF3),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  order.statusLabel,
                  style: AppTheme.body(
                    size: 10,
                    color: AppColors.mint,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: hasPhoto
                      ? (order.photoPath!.startsWith('http')
                          ? AppNetworkImage(
                              url: order.photoPath!,
                              cacheWidth: 200,
                              cacheHeight: 200,
                              fit: BoxFit.cover,
                              errorWidget: Container(
                                color: AppColors.lavender,
                                child: const Icon(Icons.image_outlined),
                              ),
                            )
                          : Image.file(
                              File(order.photoPath!),
                              cacheWidth: 200,
                              cacheHeight: 200,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: AppColors.lavender,
                                child: const Icon(Icons.image_outlined),
                              ),
                            ))
                      : Container(
                          color: AppColors.lavender,
                          child: Icon(
                            Icons.travel_explore_rounded,
                            color: AppColors.primaryPurple.withValues(alpha: 0.55),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        size: 13.5,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${order.quantity} × ₹${formatPrice(order.price)} · ${order.enquiryId}',
                      style: AppTheme.body(size: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                formatDate(order.placedAt),
                style: AppTheme.body(size: 12),
              ),
              const Spacer(),
              AppTheme.numberText(
                '₹${formatPrice(order.lineTotal)}',
                size: 15,
                color: AppColors.primaryPurple,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
