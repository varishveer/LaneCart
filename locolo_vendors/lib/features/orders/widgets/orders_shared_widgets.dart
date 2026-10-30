import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_back_button.dart';
import '../../../core/widgets/premium_button.dart';
import '../models/order_models.dart';

class OrdersSubScreenHeader extends StatelessWidget {
  const OrdersSubScreenHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          bottom: BorderSide(color: AppColors.borderGray, width: 0.6),
        ),
      ),
      child: Row(
        children: [
          PremiumBackButton(onPressed: () => Navigator.of(context).pop()),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: AppTheme.headingSerif(
                size: 20,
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

class OrdersHeroCard extends StatelessWidget {
  const OrdersHeroCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryPurple, AppColors.neonPurple],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.yellow, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTheme.body(
                    size: 22,
                    color: AppColors.white,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTheme.body(
                    size: 11,
                    color: AppColors.white.withValues(alpha: 0.82),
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

class OrdersMiniStatCard extends StatelessWidget {
  const OrdersMiniStatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.accent = AppColors.primaryPurple,
    this.softAccent = AppColors.lavender,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final Color softAccent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [softAccent, accent.withValues(alpha: 0.14)],
              ),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 17, color: accent),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: AppTheme.body(size: 11, color: AppColors.textGray),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTheme.body(
              size: 18,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class OrderFilterChips extends StatelessWidget {
  const OrderFilterChips({
    super.key,
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  final List<String> filters;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = filter == selected;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: Material(
              color: isSelected ? AppColors.primaryPurple : AppColors.white,
              borderRadius: BorderRadius.circular(20),
              elevation: isSelected ? 2 : 0,
              shadowColor: AppColors.primaryPurple.withValues(alpha: 0.2),
              child: InkWell(
                onTap: () => onSelected(filter),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryPurple
                          : AppColors.borderGray,
                    ),
                  ),
                  child: Text(
                    filter,
                    style: AppTheme.body(
                      size: 12,
                      color: isSelected ? AppColors.white : AppColors.textDark,
                      weight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class PremiumOrderCard extends StatelessWidget {
  const PremiumOrderCard({
    super.key,
    required this.order,
    required this.onViewDetails,
    required this.onMarkAsPreparing,
    required this.onMarkAsReady,
    required this.onHandToDelivery,
    required this.onApproveReturn,
    required this.onApproveExchange,
  });

  final OrderData order;
  final VoidCallback onViewDetails;
  final VoidCallback onMarkAsPreparing;
  final VoidCallback onMarkAsReady;
  final VoidCallback onHandToDelivery;
  final VoidCallback onApproveReturn;
  final VoidCallback onApproveExchange;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final style = orderStatusStyle(order.status);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.1),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.lavender.withValues(alpha: 0.55),
                  AppColors.white,
                ],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryPurple, AppColors.neonPurple],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryPurple.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    size: 21,
                    color: AppColors.yellow,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.id,
                        style: AppTheme.number(
                          size: 17,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OrderStatusBadge(status: order.status),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.primaryPurple
                                    .withValues(alpha: 0.18),
                              ),
                            ),
                            child: Text(
                              order.paymentBadgeLabel(s),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                size: 10,
                                color: AppColors.primaryPurple,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 12,
                                color: AppColors.textGray.withValues(alpha: 0.8),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                order.timeAgo,
                                style: AppTheme.body(
                                  size: 11,
                                  color: AppColors.textGray,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primaryPurple.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Text(
                    s.itemCount(order.items.length),
                    style: AppTheme.body(
                      size: 10,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.infoBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 15,
                    color: style.background.withValues(alpha: 0.9),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.forwardedByAdmin,
                      style: AppTheme.body(
                        size: 11.5,
                        color: AppColors.textDark,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (order.note != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.lavender.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.primaryPurple.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.local_shipping_outlined,
                      size: 15,
                      color: AppColors.primaryPurple,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        order.note!,
                        style: AppTheme.body(size: 11.5, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (order.closureReason != null &&
              order.closureReason!.trim().isNotEmpty &&
              order.isIssue) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: orderStatusStyle(order.status)
                        .background
                        .withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.report_gmailerrorred_outlined,
                      size: 15,
                      color: orderStatusStyle(order.status).background,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        order.closureReason!,
                        style: AppTheme.body(size: 11.5, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAFAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderGray.withValues(alpha: 0.7)),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < order.items.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(top: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryPurple.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            order.items[i].name,
                            style: AppTheme.body(size: 13, height: 1.35),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '₹${formatOrderPrice(order.items[i].price)}',
                          style: AppTheme.body(
                            size: 13,
                            color: AppColors.textDark,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.lavender.withValues(alpha: 0.5),
                        AppColors.white,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primaryPurple.withValues(alpha: 0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        s.totalAmount,
                        style: AppTheme.body(
                          size: 10,
                          color: AppColors.textGray,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      AppTheme.numberText(
                        '₹${formatOrderPrice(order.total)}',
                        size: 22,
                        color: AppColors.primaryPurple,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OrderActionButton(
                  status: order.status,
                  onViewDetails: onViewDetails,
                  onMarkAsPreparing: onMarkAsPreparing,
                  onMarkAsReady: onMarkAsReady,
                  onHandToDelivery: onHandToDelivery,
                  onApproveReturn: onApproveReturn,
                  onApproveExchange: onApproveExchange,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PremiumOrderListTile extends StatelessWidget {
  const PremiumOrderListTile({
    super.key,
    required this.order,
    required this.onTap,
  });

  final OrderData order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final style = orderStatusStyle(order.status);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.1),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withValues(alpha: 0.07),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        style.background.withValues(alpha: 0.18),
                        AppColors.lavender,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    size: 20,
                    color: style.background,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              order.id,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.number(
                                size: 15,
                                color: AppColors.primaryPurple,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OrderStatusBadge(status: order.status, compact: true),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        order.items.first.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(size: 11.5, color: AppColors.textGray),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${s.itemCount(order.items.length)} • ${order.timeAgo}',
                        style: AppTheme.body(size: 10, color: AppColors.textGray),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AppTheme.numberText(
                      '₹${formatOrderPrice(order.total)}',
                      size: 14,
                      color: AppColors.primaryPurple,
                    ),
                    const SizedBox(height: 4),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 12,
                      color: AppColors.primaryPurple.withValues(alpha: 0.45),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PremiumSaleTile extends StatelessWidget {
  const PremiumSaleTile({super.key, required this.sale});

  final TodaySaleItem sale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.lavender, Color(0xFFF0E8FF)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              size: 20,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sale.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.textDark,
                    weight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sale.orderId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            size: 9.5,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      sale.soldAt,
                      style: AppTheme.body(size: 10, color: AppColors.textGray),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          AppTheme.numberText(
            '₹${formatOrderPrice(sale.price)}',
            size: 16,
            color: AppColors.primaryPurple,
          ),
        ],
      ),
    );
  }
}

class TodaySaleItem {
  const TodaySaleItem({
    required this.productName,
    required this.price,
    required this.orderId,
    required this.soldAt,
  });

  final String productName;
  final int price;
  final String orderId;
  final String soldAt;
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final OrderStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = orderStatusStyle(status);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        style.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.body(
          size: compact ? 8 : 9,
          color: style.foreground,
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}

class OrderActionButton extends StatelessWidget {
  const OrderActionButton({
    super.key,
    required this.status,
    required this.onViewDetails,
    required this.onMarkAsPreparing,
    required this.onMarkAsReady,
    required this.onHandToDelivery,
    required this.onApproveReturn,
    required this.onApproveExchange,
  });

  final OrderStatus status;
  final VoidCallback onViewDetails;
  final VoidCallback onMarkAsPreparing;
  final VoidCallback onMarkAsReady;
  final VoidCallback onHandToDelivery;
  final VoidCallback onApproveReturn;
  final VoidCallback onApproveExchange;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (status == OrderStatus.newOrder) {
      return PremiumButton(
        label: s.markAsPreparing,
        expanded: true,
        icon: Icons.playlist_add_check_rounded,
        showArrow: false,
        onPressed: onMarkAsPreparing,
      );
    }

    if (status == OrderStatus.preparing) {
      return PremiumButton(
        label: s.markAsReady,
        expanded: true,
        icon: Icons.check_circle_outline_rounded,
        showArrow: false,
        onPressed: onMarkAsReady,
      );
    }

    if (status == OrderStatus.ready) {
      return PremiumButton(
        label: s.handToDelivery,
        expanded: true,
        onPressed: onHandToDelivery,
      );
    }

    if (status == OrderStatus.outForDelivery) {
      return PremiumButton(
        label: s.waitingAdminApproval,
        expanded: true,
        icon: Icons.hourglass_top_rounded,
        showArrow: false,
        onPressed: onViewDetails,
      );
    }

    if (status == OrderStatus.returnRequested) {
      return PremiumButton(
        label: s.approveReturnReceived,
        expanded: true,
        icon: Icons.assignment_turned_in_outlined,
        showArrow: false,
        onPressed: onApproveReturn,
      );
    }

    if (status == OrderStatus.exchangeRequested) {
      return PremiumButton(
        label: s.approveExchangeDelivered,
        expanded: true,
        icon: Icons.local_shipping_outlined,
        showArrow: false,
        onPressed: onApproveExchange,
      );
    }

    return PremiumButton(
      label: s.viewOrderDetails,
      expanded: true,
      onPressed: onViewDetails,
    );
  }
}
