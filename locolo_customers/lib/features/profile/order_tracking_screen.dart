import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/orders/local_order_store.dart';
import '../../core/orders/return_request_service.dart';
import '../../core/review/review_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/write_review_sheet.dart';
import 'order_return_screen.dart';
import 'support_screen.dart';

/// Dedicated cart-order tracking timeline with live refresh while open.
class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, required this.orderId});

  final String orderId;

  static Future<void> open(BuildContext context, {required String orderId}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderTrackingScreen(orderId: orderId),
      ),
    );
  }

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  static const _pollInterval = Duration(seconds: 8);

  Timer? _pollTimer;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    ReviewService.instance.fetchMyReviews();
    _pollTimer = Timer.periodic(_pollInterval, (_) => _refresh(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh({bool silent = false}) async {
    if (_refreshing) return;
    _refreshing = true;
    if (!silent && mounted) setState(() {});
    try {
      await LocalOrderStore.instance.refreshFromBackend();
    } finally {
      _refreshing = false;
      if (mounted) setState(() {});
    }
  }

  LocalOrder? _findOrder() =>
      LocalOrderStore.instance.findByAnyId(widget.orderId);

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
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
                        s.trackOrderTitle,
                        style: AppTheme.headingSerif(
                          size: 24,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                    if (_refreshing)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: LocalOrderStore.instance,
                  builder: (context, _) {
                    final order = _findOrder();
                    if (order == null) {
                      return RefreshIndicator(
                        color: AppColors.primaryPurple,
                        onRefresh: _refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 120),
                            Center(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 32),
                                child: Text(
                                  s.orderNotFoundRetry,
                                  textAlign: TextAlign.center,
                                  style: AppTheme.body(size: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return RefreshIndicator(
                      color: AppColors.primaryPurple,
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _OrderHeaderCard(
                            order: order,
                            formatPrice: _formatPrice,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            s.orderTrackingSubtitle,
                            style: AppTheme.body(size: 12.5),
                          ),
                          const SizedBox(height: 12),
                          _TrackingTimeline(order: order),
                          _OrderProductsReviewCard(order: order),
                          if (order.isCancelled) ...[
                            if (order.cancelReason.trim().isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F0),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFFFCDD2),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.orderCancelledByAdmin,
                                      style: AppTheme.body(
                                        size: 14,
                                        color: AppColors.textDark,
                                        weight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      s.adminCancelNote(
                                        order.cancelReason.trim(),
                                      ),
                                      style: AppTheme.body(
                                        size: 13,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: AppSurfaces.card(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    s.contactSupportForQueries,
                                    style: AppTheme.body(
                                      size: 13,
                                      height: 1.4,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  PremiumButton(
                                    label: s.contactSupportCta,
                                    expanded: true,
                                    showArrow: true,
                                    icon: Icons.support_agent_rounded,
                                    size: PremiumButtonSize.compact,
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => const SupportScreen(),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (order.isPaymentPending && !order.isCancelled) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.lavender
                                    .withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                s.paymentVerificationPending,
                                style: AppTheme.body(
                                  size: 13,
                                  height: 1.4,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ] else if (order.isPaymentVerified &&
                              !order.isCancelled) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.mint.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                s.paidViaUpi,
                                style: AppTheme.body(
                                  size: 13,
                                  height: 1.4,
                                  color: AppColors.textDark,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ] else if (order.paymentMethod == 'cod' &&
                              !order.isCancelled) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.lavender
                                    .withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                s.cashOnDelivery,
                                style: AppTheme.body(
                                  size: 13,
                                  height: 1.4,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ],
                          if (order.isDelivered) ...[
                            const SizedBox(height: 16),
                            _DeliveredReturnSection(
                              orderApiId: order.apiId,
                              orderNumber: order.orderNumber.isNotEmpty
                                  ? order.orderNumber
                                  : order.id,
                            ),
                          ],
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

class _OrderHeaderCard extends StatelessWidget {
  const _OrderHeaderCard({
    required this.order,
    required this.formatPrice,
  });

  final LocalOrder order;
  final String Function(int) formatPrice;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppSurfaces.card(borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.orderNumber.isNotEmpty ? order.orderNumber : order.id,
                  style: AppTheme.body(
                    size: 15,
                    color: AppColors.textDark,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: order.isCancelled
                      ? const Color(0xFFFFEBEE)
                      : order.isDelivered
                          ? AppColors.mint.withValues(alpha: 0.25)
                          : AppColors.lavender,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  order.statusLabel,
                  style: AppTheme.body(
                    size: 10,
                    color: order.isCancelled
                        ? const Color(0xFFC62828)
                        : order.isDelivered
                            ? const Color(0xFF1B7A4E)
                            : AppColors.neonPurple,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            s.itemsCount(order.itemCount),
            style: AppTheme.body(size: 13),
          ),
          if (order.lines.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final line in order.lines.take(4)) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '${line.quantity}× ${line.productName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 12.5,
                    color: AppColors.textGray,
                  ),
                ),
              ),
            ],
            if (order.lines.length > 4)
              Text(
                '+${order.lines.length - 4} more',
                style: AppTheme.body(size: 12, color: AppColors.textGray),
              ),
          ],
          if (order.deliveryAddress.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.neonPurple,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.deliveryAddress.trim(),
                    style: AppTheme.body(
                      size: 12.5,
                      height: 1.35,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          AppTheme.numberText(
            '₹${formatPrice(order.displayTotal)}',
            size: 18,
            color: AppColors.primaryPurple,
          ),
        ],
      ),
    );
  }
}

class _TrackingTimeline extends StatelessWidget {
  const _TrackingTimeline({required this.order});

  final LocalOrder order;

  String? _fmt(DateTime? value) {
    if (value == null) return null;
    final local = value.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year} · $h:$min';
  }

  int _rank(LocalOrderStatus status) {
    return switch (status) {
      LocalOrderStatus.placed => 0,
      LocalOrderStatus.confirming => 1,
      LocalOrderStatus.outForDelivery => 2,
      LocalOrderStatus.delivered => 3,
      LocalOrderStatus.cancelled => -1,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;

    if (order.isCancelled) {
      return _TimelineCard(
        children: [
          _TimelineStep(
            title: s.trackStepPlaced,
            timeLabel: _fmt(order.placedAt),
            done: true,
            active: false,
            isLast: false,
          ),
          _TimelineStep(
            title: s.trackStepCancelled,
            timeLabel: _fmt(order.cancelledAt),
            done: true,
            active: false,
            isLast: true,
            danger: true,
          ),
        ],
      );
    }

    final rank = _rank(order.status);
    final placedDone = rank >= 0;
    final packingDone = rank > 1;
    final ofdDone = rank > 2;
    final deliveredDone = rank >= 3;

    final placedActive = rank == 0;
    final packingActive = rank == 1;
    final ofdActive = rank == 2;

    // If packing was skipped (no stamp), still show a time once past packing.
    final packingTime = order.packingAt ??
        (packingDone || packingActive
            ? (order.outForDeliveryAt ?? order.deliveredAt)
            : null);
    final ofdTime = order.outForDeliveryAt ??
        (ofdDone || ofdActive ? order.deliveredAt : null);

    return _TimelineCard(
      children: [
        _TimelineStep(
          title: s.trackStepPlaced,
          timeLabel: _fmt(order.placedAt) ??
              (placedActive ? s.trackStepInProgress : null),
          done: placedDone && !placedActive,
          active: placedActive,
          isLast: false,
        ),
        _TimelineStep(
          title: s.trackStepPacking,
          timeLabel: _fmt(packingTime) ??
              (packingActive ? s.trackStepInProgress : null),
          done: packingDone,
          active: packingActive,
          isLast: false,
          muted: rank < 1,
        ),
        _TimelineStep(
          title: s.trackStepOutForDelivery,
          timeLabel:
              _fmt(ofdTime) ?? (ofdActive ? s.trackStepInProgress : null),
          done: ofdDone,
          active: ofdActive,
          isLast: false,
          muted: rank < 2,
        ),
        _TimelineStep(
          title: s.trackStepDelivered,
          timeLabel: _fmt(order.deliveredAt),
          done: deliveredDone,
          active: false,
          isLast: true,
          muted: rank < 3,
        ),
      ],
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      decoration: AppSurfaces.card(borderRadius: BorderRadius.circular(20)),
      child: Column(children: children),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.done,
    required this.active,
    required this.isLast,
    this.timeLabel,
    this.muted = false,
    this.danger = false,
  });

  final String title;
  final String? timeLabel;
  final bool done;
  final bool active;
  final bool isLast;
  final bool muted;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? const Color(0xFFC62828)
        : active
            ? AppColors.primaryPurple
            : done
                ? AppColors.mint
                : AppColors.borderGray;

    final showCheck = done || danger;
    // Active in-progress: solid ring with inner dot (not a checkmark).
    final showActiveDot = active && !done && !danger;

    return Opacity(
      opacity: muted && !active ? 0.4 : 1,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: showCheck
                      ? color
                      : showActiveDot
                          ? AppColors.white
                          : AppColors.white,
                  border: Border.all(color: color, width: 2),
                ),
                child: showCheck
                    ? Icon(
                        danger ? Icons.close_rounded : Icons.check_rounded,
                        size: 11,
                        color: AppColors.white,
                      )
                    : showActiveDot
                        ? Center(
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: color,
                              ),
                            ),
                          )
                        : null,
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: timeLabel != null && timeLabel!.isNotEmpty ? 48 : 36,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: done
                      ? color.withValues(alpha: 0.45)
                      : AppColors.borderGray,
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 8 : 22, top: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.body(
                      size: 14,
                      color: active || done || danger
                          ? AppColors.textDark
                          : AppColors.textGray,
                      weight: active ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  if (timeLabel != null && timeLabel!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      timeLabel!,
                      style: AppTheme.body(
                        size: 11.5,
                        color: active
                            ? AppColors.primaryPurple
                            : AppColors.textGray,
                        weight: active ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Return / exchange CTA — only while backend eligibility window is open (30 min).
class _DeliveredReturnSection extends StatefulWidget {
  const _DeliveredReturnSection({
    required this.orderApiId,
    required this.orderNumber,
  });

  final String orderApiId;
  final String orderNumber;

  @override
  State<_DeliveredReturnSection> createState() =>
      _DeliveredReturnSectionState();
}

class _DeliveredReturnSectionState extends State<_DeliveredReturnSection> {
  final _service = ReturnRequestService();
  ReturnEligibility? _eligibility;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final eligibility = await _service.getEligibility(widget.orderApiId);
      if (!mounted) return;
      setState(() {
        _eligibility = eligibility;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SizedBox.shrink();
    final eligibility = _eligibility;
    if (eligibility == null || !eligibility.eligible) {
      return const SizedBox.shrink();
    }

    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: AppSurfaces.card(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.returnExchangePolicyTitle,
            style: AppTheme.body(
              size: 14,
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.returnExchangePolicyBody,
            style: AppTheme.body(
              size: 12.5,
              height: 1.4,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 12),
          PremiumButton(
            label: s.requestReturnExchange,
            expanded: true,
            showArrow: true,
            icon: Icons.assignment_return_outlined,
            size: PremiumButtonSize.compact,
            onPressed: () async {
              final ok = await OrderReturnScreen.open(
                context,
                orderApiId: widget.orderApiId,
                orderNumber: widget.orderNumber,
              );
              if (ok == true && mounted) {
                await LocalOrderStore.instance.refreshFromBackend();
                await _load();
              }
            },
          ),
        ],
      ),
    );
  }
}

class _OrderProductsReviewCard extends StatelessWidget {
  const _OrderProductsReviewCard({required this.order});

  final LocalOrder order;

  @override
  Widget build(BuildContext context) {
    if (order.lines.isEmpty) return const SizedBox.shrink();

    final orderId =
        order.orderNumber.isNotEmpty ? order.orderNumber : order.id;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: AppSurfaces.card(borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.rate_review_outlined,
                  color: AppColors.primaryPurple, size: 20),
              const SizedBox(width: 8),
              Text(
                'Rate & Review Products',
                style: AppTheme.body(
                  size: 15,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: ReviewService.instance,
            builder: (context, _) {
              return Column(
                children: [
                  for (final line in order.lines) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.lavender.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              AppColors.primaryPurple.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: line.imageUrl != null
                                  ? AppNetworkImage(
                                      url: line.imageUrl!,
                                      cacheWidth: 200,
                                      cacheHeight: 200,
                                      fit: BoxFit.cover,
                                      errorWidget: const ColoredBox(
                                        color: AppColors.lavender,
                                        child: Icon(Icons.shopping_bag_outlined,
                                            size: 20,
                                            color: AppColors.primaryPurple),
                                      ),
                                    )
                                  : const ColoredBox(
                                      color: AppColors.lavender,
                                      child: Icon(Icons.shopping_bag_outlined,
                                          size: 20,
                                          color: AppColors.primaryPurple),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  line.productName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    size: 13,
                                    color: AppColors.textDark,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Qty: ${line.quantity} • ₹${line.lineTotal}',
                                  style: AppTheme.body(
                                      size: 11.5, color: AppColors.textGray),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (ReviewService.instance
                              .isReviewed(line.productId, orderId)) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF8E1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.yellow),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.star_rounded,
                                      size: 15, color: AppColors.yellow),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${ReviewService.instance.getMyRating(line.productId, orderId)} ★',
                                    style: AppTheme.body(
                                      size: 12,
                                      color: AppColors.textDark,
                                      weight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else ...[
                            Material(
                              color: AppColors.primaryPurple,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () async {
                                  final submitted =
                                      await WriteReviewSheet.show(
                                    context,
                                    productId: line.productId,
                                    productName: line.productName,
                                    orderId: orderId,
                                  );
                                  if (submitted == true && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Thank you! Your review has been published.'),
                                        backgroundColor:
                                            AppColors.primaryPurple,
                                      ),
                                    );
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 7),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.star_outline_rounded,
                                          size: 14, color: AppColors.white),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Review',
                                        style: AppTheme.body(
                                          size: 12,
                                          color: AppColors.white,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
