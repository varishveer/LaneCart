import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_back_button.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'models/order_models.dart';
import 'order_service.dart';
import 'widgets/closure_reason_dialog.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.order});

  final OrderData order;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen>
    with SingleTickerProviderStateMixin {
  late OrderData _order;
  late final AnimationController _entranceController;
  final _orderService = OrderService();
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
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

  String _actorLabel(AppStrings s, String? actor, {bool isRequest = false}) {
    if (isRequest) {
      return switch (actor) {
        'vendor' => s.requestedByYou,
        'admin' => s.requestedByLaneCart,
        'customer' => s.requestedByCustomer,
        _ => actor == null || actor.isEmpty ? '' : s.byActor(actor),
      };
    }
    return switch (actor) {
      'vendor' => s.cancelledByYou,
      'admin' => s.cancelledByLaneCart,
      'customer' => s.cancelledByCustomer,
      _ => actor == null || actor.isEmpty ? '' : s.byActor(actor),
    };
  }

  Future<void> _updateStatus(
    OrderStatus status, {
    String? closureReason,
    String? successMessage,
  }) async {
    if (_updating) return;
    setState(() => _updating = true);
    final s = context.s;
    final message = successMessage ?? s.orderUpdated;

    try {
      final updatedOrder = await _orderService.updateOrderStatus(
        orderId: _order.backendId,
        status: status,
        closureReason: closureReason,
        isCustomerCart: _order.isCustomerCart,
      );
      if (!mounted) return;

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

      Navigator.of(context).pop(updatedOrder);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _updating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.primaryPurple,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _updating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.failedUpdateOrder),
          backgroundColor: AppColors.primaryPurple,
        ),
      );
    }
  }

  Future<void> _markAsPreparing() => _updateStatus(
        OrderStatus.preparing,
        successMessage: context.s.orderMovedToPreparing(_order.id),
      );

  Future<void> _markAsReady() => _updateStatus(
        OrderStatus.ready,
        successMessage: context.s.orderMovedToReady(_order.id),
      );

  Future<void> _handToDelivery() => _updateStatus(
        OrderStatus.outForDelivery,
        successMessage: context.s.orderHandedToDelivery(_order.id),
      );

  Future<void> _markWithReason(OrderStatus status, String title) async {
    final s = context.s;
    final reason = await showClosureReasonDialog(
      context,
      title: title,
      hint: s.writeReasonRequired,
    );
    if (reason == null || !mounted) return;

    final label = switch (status) {
      OrderStatus.cancelled => s.statusCancelledLabel,
      OrderStatus.returned => s.statusReturnedLabel,
      OrderStatus.exchanged => s.statusExchangedLabel,
      _ => s.statusUpdatedLabel,
    };

    await _updateStatus(
      status,
      closureReason: reason,
      successMessage: s.orderMarkedAs(_order.id, label),
    );
  }

  Future<void> _confirmReturnReceived() => _updateStatus(
        OrderStatus.returned,
        successMessage: context.s.orderMarkedReturned(_order.id),
      );

  Future<void> _confirmExchangeDelivered() => _updateStatus(
        OrderStatus.exchanged,
        successMessage: context.s.orderMarkedExchanged(_order.id),
      );

  void _goBack() {
    if (_order.status != widget.order.status) {
      Navigator.of(context).pop(_order);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final statusStyle = orderStatusStyle(_order.status);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: StaggeredEntrance(
                controller: _entranceController,
                index: 0,
                child: Row(
                  children: [
                    PremiumBackButton(onPressed: _goBack),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.orderDetails,
                        style: AppTheme.headingSerif(
                          size: 22,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _StatusBadge(style: statusStyle),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: _InfoCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _order.id,
                                  style: AppTheme.body(
                                    size: 18,
                                    color: AppColors.textDark,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                _order.timeAgo,
                                style: AppTheme.body(size: 12, color: AppColors.textGray),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.admin_panel_settings_outlined,
                                size: 16,
                                color: AppColors.primaryPurple.withValues(alpha: 0.8),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                s.forwardedByAdmin,
                                style: AppTheme.body(
                                  size: 13,
                                  color: AppColors.textGray,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          if (_order.isCustomerCart &&
                              (_order.customerName.isNotEmpty ||
                                  _order.customerMobile.isNotEmpty ||
                                  _order.deliveryAddress.isNotEmpty)) ...[
                            const SizedBox(height: 14),
                            const Divider(height: 1),
                            const SizedBox(height: 12),
                            Text(
                              'Customer',
                              style: AppTheme.body(
                                size: 12,
                                color: AppColors.textGray,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (_order.customerName.isNotEmpty)
                              Text(
                                _order.customerName,
                                style: AppTheme.body(
                                  size: 15,
                                  color: AppColors.textDark,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            if (_order.customerMobile.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                _order.customerMobile,
                                style: AppTheme.body(
                                  size: 13,
                                  color: AppColors.primaryPurple,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (_order.deliveryAddress.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                _order.deliveryAddress,
                                style: AppTheme.body(
                                  size: 13,
                                  color: AppColors.textDark,
                                  height: 1.35,
                                ),
                              ),
                            ],
                            if (_order.assignedRiderName.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Rider: ${_order.assignedRiderName}',
                                style: AppTheme.body(
                                  size: 12,
                                  color: AppColors.textGray,
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_order.closureReason != null &&
                      _order.closureReason!.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 2,
                      child: _InfoCard(
                        title: switch (_order.status) {
                          OrderStatus.cancelled => s.cancellationReason,
                          OrderStatus.returnRequested => s.returnRequest,
                          OrderStatus.returned => s.returnReason,
                          OrderStatus.exchangeRequested => s.exchangeRequest,
                          OrderStatus.exchanged => s.exchangeReason,
                          _ => s.closureReasonTitle,
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _order.closureReason!,
                              style: AppTheme.body(size: 13, height: 1.4),
                            ),
                            if (_order.closedAt != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                '${s.closedOn(formatClosedAt(_order.closedAt))}'
                                '${_order.closedBy != null ? ' • ${_actorLabel(s, _order.closedBy)}' : ''}',
                                style: AppTheme.body(
                                  size: 11,
                                  color: AppColors.textGray,
                                ),
                              ),
                            ],
                            if (_order.issueRequestedAt != null &&
                                (_order.status == OrderStatus.returnRequested ||
                                    _order.status == OrderStatus.exchangeRequested ||
                                    _order.status == OrderStatus.returned ||
                                    _order.status == OrderStatus.exchanged)) ...[
                              const SizedBox(height: 8),
                              Text(
                                '${s.requestedOn(formatClosedAt(_order.issueRequestedAt))}'
                                '${_order.issueRequestedBy != null ? ' • ${_actorLabel(s, _order.issueRequestedBy, isRequest: true)}' : ''}',
                                style: AppTheme.body(
                                  size: 11,
                                  color: AppColors.textGray,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (_order.note != null) ...[
                    const SizedBox(height: 12),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 2,
                      child: _InfoCard(
                        title: s.adminNote,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: AppColors.primaryPurple.withValues(alpha: 0.8),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _order.note!,
                                style: AppTheme.body(size: 13, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: _InfoCard(
                      title: s.orderedProducts,
                      child: Column(
                        children: [
                          for (var i = 0; i < _order.items.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            _ProductRow(item: _order.items[i]),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: _InfoCard(
                      title: s.paymentSummary,
                      child: Column(
                        children: [
                          _SummaryRow(
                            label: s.subtotal,
                            value: '₹${formatOrderPrice(_order.subtotal)}',
                          ),
                          const SizedBox(height: 8),
                          _SummaryRow(
                            label: s.deliveryFee,
                            value: _order.deliveryFee == 0
                                ? s.free
                                : '₹${formatOrderPrice(_order.deliveryFee)}',
                          ),
                          const SizedBox(height: 8),
                          _SummaryRow(
                            label: s.paymentMethod,
                            value: _order.paymentDetailLabel(s),
                          ),
                          const Divider(height: 22, color: AppColors.borderGray),
                          _SummaryRow(
                            label: s.totalAmountTitle,
                            value: '₹${formatOrderPrice(_order.total)}',
                            emphasized: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_order.status == OrderStatus.newOrder)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: PremiumButton(
                        label: s.markAsPreparing,
                        expanded: true,
                        icon: Icons.playlist_add_check_rounded,
                        showArrow: false,
                        onPressed: _updating ? null : _markAsPreparing,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _updating
                            ? null
                            : () => _markWithReason(
                                  OrderStatus.cancelled,
                                  s.cancelOrderTitle,
                                ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD32F2F),
                          side: const BorderSide(color: Color(0xFFD32F2F)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: Text(
                          s.cancelOrder,
                          style: AppTheme.body(
                            size: 14,
                            color: const Color(0xFFD32F2F),
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (_order.status == OrderStatus.preparing)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: PremiumButton(
                        label: s.markAsReady,
                        expanded: true,
                        icon: Icons.check_circle_outline_rounded,
                        showArrow: false,
                        onPressed: _updating ? null : _markAsReady,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _updating
                            ? null
                            : () => _markWithReason(
                                  OrderStatus.cancelled,
                                  s.cancelOrderTitle,
                                ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD32F2F),
                          side: const BorderSide(color: Color(0xFFD32F2F)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: Text(
                          s.cancelOrder,
                          style: AppTheme.body(
                            size: 14,
                            color: const Color(0xFFD32F2F),
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (_order.status == OrderStatus.ready)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: PremiumButton(
                        label: s.handToDelivery,
                        expanded: true,
                        onPressed: _updating ? null : _handToDelivery,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _updating
                            ? null
                            : () => _markWithReason(
                                  OrderStatus.cancelled,
                                  s.cancelOrderTitle,
                                ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD32F2F),
                          side: const BorderSide(color: Color(0xFFD32F2F)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: Text(
                          s.cancelOrder,
                          style: AppTheme.body(
                            size: 14,
                            color: const Color(0xFFD32F2F),
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (_order.status == OrderStatus.outForDelivery)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _InfoCard(
                  title: s.deliveryApprovalPending,
                  child: Text(
                    s.deliveryApprovalBody,
                    style: AppTheme.body(size: 13, height: 1.4),
                  ),
                ),
              )
            else if (_order.status == OrderStatus.delivered)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: _InfoCard(
                  title: s.issueWorkflow,
                  child: Text(
                    s.issueWorkflowBody,
                    style: AppTheme.body(size: 13, height: 1.4),
                  ),
                ),
              )
            else if (_order.status == OrderStatus.returnRequested)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: PremiumButton(
                    label: s.approveReturnReceived,
                    expanded: true,
                    icon: Icons.assignment_turned_in_outlined,
                    showArrow: false,
                    onPressed: _updating ? null : _confirmReturnReceived,
                  ),
                ),
              )
            else if (_order.status == OrderStatus.exchangeRequested)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: PremiumButton(
                    label: s.approveExchangeDelivered,
                    expanded: true,
                    icon: Icons.local_shipping_outlined,
                    showArrow: false,
                    onPressed: _updating ? null : _confirmExchangeDelivered,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({this.title, required this.child});

  final String? title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: AppTheme.body(
                size: 12,
                color: AppColors.primaryPurple,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
          ],
          child,
        ],
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.item});

  final OrderLineItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.infoBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              size: 20,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.name,
              style: AppTheme.body(
                size: 13,
                color: AppColors.textDark,
                weight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          AppTheme.numberText(
            '₹${formatOrderPrice(item.price)}',
            size: 13,
            color: AppColors.primaryPurple,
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
        Flexible(
          flex: 2,
          child: Text(
            label,
            style: AppTheme.body(
              size: emphasized ? 13 : 12,
              color: emphasized ? AppColors.textDark : AppColors.textGray,
              weight: emphasized ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          flex: 3,
          child: AppTheme.numberText(
            value,
            size: emphasized ? 18 : 12,
            color: emphasized ? AppColors.primaryPurple : AppColors.textDark,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.style});

  final OrderStatusStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        style.label,
        style: AppTheme.body(
          size: 10,
          color: style.foreground,
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}
