import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/locale_controller.dart';

AppStrings get _s => AppStrings(LocaleController.instance.language);

enum OrderStatus {
  newOrder,
  preparing,
  ready,
  outForDelivery,
  delivered,
  cancelled,
  returnRequested,
  returned,
  exchangeRequested,
  exchanged,
}

class OrderLineItem {
  const OrderLineItem({
    required this.name,
    required this.price,
    this.quantity = 1,
  });

  final String name;
  final int price;
  final int quantity;

  factory OrderLineItem.fromJson(Map<String, dynamic> json) {
    return OrderLineItem(
      name: json['name']?.toString() ?? _s.fallbackItemName,
      price: (json['lineTotal'] as num?)?.toInt() ??
          (json['price'] as num?)?.toInt() ??
          0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

class OrderData {
  const OrderData({
    required this.backendId,
    required this.id,
    required this.status,
    required this.timeAgo,
    required this.items,
    this.note,
    this.paymentMethod = '',
    this.paymentStatus = '',
    this.deliveryFee = 0,
    this.createdAt,
    this.closureReason,
    this.issueRequestedAt,
    this.issueRequestedBy,
    this.closedAt,
    this.closedBy,
    this.isCustomerCart = false,
    this.customerName = '',
    this.customerMobile = '',
    this.deliveryAddress = '',
    this.assignedRiderName = '',
    this.market = '',
  });

  final String backendId;
  final String id;
  final OrderStatus status;
  final String timeAgo;
  final List<OrderLineItem> items;
  final String? note;
  /// Raw API method: `cod`, `upi`, or legacy display text.
  final String paymentMethod;
  /// Raw API status: `cod`, `pending`, `paid`, `failed`.
  final String paymentStatus;
  final int deliveryFee;
  final DateTime? createdAt;
  final String? closureReason;
  final DateTime? issueRequestedAt;
  final String? issueRequestedBy;
  final DateTime? closedAt;
  final String? closedBy;
  /// True when this row is a customer-app CartOrder (not legacy vendor Order).
  final bool isCustomerCart;
  final String customerName;
  final String customerMobile;
  final String deliveryAddress;
  final String assignedRiderName;
  final String market;

  /// Short chip label for list cards.
  String paymentBadgeLabel(AppStrings s) =>
      formatPaymentLabel(method: paymentMethod, status: paymentStatus, s: s)
          .short;

  /// Full line for order details payment summary.
  String paymentDetailLabel(AppStrings s) =>
      formatPaymentLabel(method: paymentMethod, status: paymentStatus, s: s)
          .detail;

  int get subtotal => items.fold(0, (sum, item) => sum + item.price);
  int get total => subtotal + deliveryFee;

  bool get isIssue =>
      status == OrderStatus.cancelled ||
      status == OrderStatus.returnRequested ||
      status == OrderStatus.returned ||
      status == OrderStatus.exchangeRequested ||
      status == OrderStatus.exchanged;

  bool get countsForEarnings => status == OrderStatus.delivered;

  OrderData copyWith({
    OrderStatus? status,
    String? closureReason,
    DateTime? issueRequestedAt,
    String? issueRequestedBy,
    DateTime? closedAt,
    String? closedBy,
  }) {
    return OrderData(
      backendId: backendId,
      id: id,
      status: status ?? this.status,
      timeAgo: timeAgo,
      items: items,
      note: note,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus,
      deliveryFee: deliveryFee,
      createdAt: createdAt,
      closureReason: closureReason ?? this.closureReason,
      issueRequestedAt: issueRequestedAt ?? this.issueRequestedAt,
      issueRequestedBy: issueRequestedBy ?? this.issueRequestedBy,
      closedAt: closedAt ?? this.closedAt,
      closedBy: closedBy ?? this.closedBy,
      isCustomerCart: isCustomerCart,
      customerName: customerName,
      customerMobile: customerMobile,
      deliveryAddress: deliveryAddress,
      assignedRiderName: assignedRiderName,
      market: market,
    );
  }

  factory OrderData.fromJson(Map<String, dynamic> json) {
    final createdAtRaw = json['createdAt']?.toString();
    final createdAt =
        createdAtRaw != null ? DateTime.tryParse(createdAtRaw) : null;
    final closedAtRaw = json['closedAt']?.toString();
    final closedAt =
        closedAtRaw != null ? DateTime.tryParse(closedAtRaw) : null;
    final issueRequestedAtRaw = json['issueRequestedAt']?.toString();
    final issueRequestedAt = issueRequestedAtRaw != null
        ? DateTime.tryParse(issueRequestedAtRaw)
        : null;

    return OrderData(
      backendId: json['id']?.toString() ?? '',
      id: json['orderNumber']?.toString() ?? json['id']?.toString() ?? '',
      status: orderStatusFromApi(json['status']?.toString() ?? 'new'),
      timeAgo: formatTimeAgo(createdAt),
      items: (json['items'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => OrderLineItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      note: json['note']?.toString(),
      paymentMethod: json['paymentMethod']?.toString() ?? '',
      paymentStatus: json['paymentStatus']?.toString() ?? '',
      deliveryFee: (json['deliveryFee'] as num?)?.toInt() ?? 0,
      createdAt: createdAt,
      closureReason: json['closureReason']?.toString(),
      issueRequestedAt: issueRequestedAt,
      issueRequestedBy: json['issueRequestedBy']?.toString(),
      closedAt: closedAt,
      closedBy: json['closedBy']?.toString(),
      isCustomerCart: false,
      customerName: json['customerName']?.toString() ?? '',
      customerMobile: json['customerMobile']?.toString() ?? '',
      deliveryAddress: json['deliveryAddress']?.toString() ?? '',
      assignedRiderName: json['assignedRiderName']?.toString() ?? '',
      market: json['market']?.toString() ?? '',
    );
  }

  /// Customer CartOrder JSON from `/api/vendors/cart-orders`.
  factory OrderData.fromCustomerCartJson(Map<String, dynamic> json) {
    final createdAtRaw = json['createdAt']?.toString();
    final createdAt =
        createdAtRaw != null ? DateTime.tryParse(createdAtRaw) : null;
    final lines = (json['vendorItems'] as List<dynamic>? ??
            json['items'] as List<dynamic>? ??
            [])
        .whereType<Map>()
        .map((item) => OrderLineItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    return OrderData(
      backendId: json['id']?.toString() ?? '',
      id: json['orderNumber']?.toString() ?? json['id']?.toString() ?? '',
      status: customerCartStatusFromApi(json['status']?.toString() ?? 'placed'),
      timeAgo: formatTimeAgo(createdAt),
      items: lines,
      note: json['note']?.toString(),
      paymentMethod: json['paymentMethod']?.toString() ?? 'cod',
      paymentStatus: json['paymentStatus']?.toString() ?? '',
      deliveryFee: (json['otherCharges'] as num?)?.toInt() ?? 0,
      createdAt: createdAt,
      isCustomerCart: true,
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerMobile: json['customerMobile']?.toString() ?? '',
      deliveryAddress: json['deliveryAddress']?.toString() ?? '',
      assignedRiderName: json['assignedRiderName']?.toString() ?? '',
      market: json['market']?.toString() ?? '',
    );
  }
}

class PaymentDisplayLabel {
  const PaymentDisplayLabel({required this.short, required this.detail});

  final String short;
  final String detail;
}

/// Maps raw `cod` / `upi` (+ status) to clear vendor-facing labels.
PaymentDisplayLabel formatPaymentLabel({
  required String method,
  required String status,
  required AppStrings s,
}) {
  final m = method.trim().toLowerCase();
  final st = status.trim().toLowerCase();

  final isCod = m == 'cod' ||
      st == 'cod' ||
      m.contains('cash') ||
      m == 'cash on delivery';
  if (isCod) {
    return PaymentDisplayLabel(
      short: s.paymentCodShort,
      detail: s.paymentCodDetail,
    );
  }

  final isUpi = m == 'upi' || m.contains('upi');
  if (isUpi) {
    if (st == 'paid') {
      return PaymentDisplayLabel(
        short: s.paymentUpiPaidShort,
        detail: s.paymentUpiPaidDetail,
      );
    }
    if (st == 'failed') {
      return PaymentDisplayLabel(
        short: s.paymentUpiFailedShort,
        detail: s.paymentUpiFailedDetail,
      );
    }
    return PaymentDisplayLabel(
      short: s.paymentUpiPendingShort,
      detail: s.paymentUpiPendingDetail,
    );
  }

  if (m.isEmpty || m == 'upi/cod') {
    return PaymentDisplayLabel(
      short: s.paidViaLaneCart,
      detail: s.paidViaLaneCart,
    );
  }

  // Legacy free-text (e.g. "Paid via Lane Cart") — show as-is.
  return PaymentDisplayLabel(short: method.trim(), detail: method.trim());
}

OrderStatus customerCartStatusFromApi(String status) {
  return switch (status) {
    'confirming' => OrderStatus.preparing,
    'out_for_delivery' => OrderStatus.outForDelivery,
    'delivered' => OrderStatus.delivered,
    'cancelled' => OrderStatus.cancelled,
    _ => OrderStatus.newOrder,
  };
}

String customerCartStatusToApi(OrderStatus status) {
  return switch (status) {
    OrderStatus.preparing => 'confirming',
    OrderStatus.outForDelivery || OrderStatus.ready => 'out_for_delivery',
    _ => throw StateError('Unsupported cart status for vendor: $status'),
  };
}

OrderStatus orderStatusFromApi(String status) {
  return switch (status) {
    'preparing' => OrderStatus.preparing,
    'ready' => OrderStatus.ready,
    'out_for_delivery' => OrderStatus.outForDelivery,
    'delivered' => OrderStatus.delivered,
    'cancelled' => OrderStatus.cancelled,
    'return_requested' => OrderStatus.returnRequested,
    'returned' => OrderStatus.returned,
    'exchange_requested' => OrderStatus.exchangeRequested,
    'exchanged' => OrderStatus.exchanged,
    _ => OrderStatus.newOrder,
  };
}

String orderStatusToApi(OrderStatus status) {
  return switch (status) {
    OrderStatus.preparing => 'preparing',
    OrderStatus.ready => 'ready',
    OrderStatus.outForDelivery => 'out_for_delivery',
    OrderStatus.delivered => 'delivered',
    OrderStatus.cancelled => 'cancelled',
    OrderStatus.returnRequested => 'return_requested',
    OrderStatus.returned => 'returned',
    OrderStatus.exchangeRequested => 'exchange_requested',
    OrderStatus.exchanged => 'exchanged',
    OrderStatus.newOrder => 'new',
  };
}

bool orderStatusRequiresReason(OrderStatus status) {
  return status == OrderStatus.cancelled ||
      status == OrderStatus.returnRequested ||
      status == OrderStatus.exchangeRequested;
}

String formatTimeAgo(DateTime? dateTime) {
  if (dateTime == null) return _s.justNow;

  final now = DateTime.now();
  final diff = now.difference(dateTime.toLocal());

  if (diff.inSeconds < 45) return _s.justNow;
  if (diff.inMinutes < 1) return _s.secsAgo(diff.inSeconds);
  if (diff.inMinutes < 60) return _s.minsAgo(diff.inMinutes);
  if (diff.inHours < 24) return _s.hrsAgo(diff.inHours);

  final yesterday = DateTime(now.year, now.month, now.day - 1);
  final orderDay = DateTime(dateTime.year, dateTime.month, dateTime.day);
  if (orderDay == yesterday) return _s.yesterday;

  final days = diff.inDays;
  if (days == 1) return _s.oneDayAgo;
  return _s.daysAgo(days);
}

String formatClosedAt(DateTime? dateTime) {
  if (dateTime == null) return '—';
  final local = dateTime.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final year = local.year;
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? _s.periodPm : _s.periodAm;
  return '$day/$month/$year, $hour:$minute $period';
}

bool isTodayOrder(OrderData order) {
  final createdAt = order.createdAt;
  if (createdAt == null) return false;

  final now = DateTime.now();
  return createdAt.year == now.year &&
      createdAt.month == now.month &&
      createdAt.day == now.day;
}

class OrderStatusStyle {
  const OrderStatusStyle({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;
}

OrderStatusStyle orderStatusStyle(OrderStatus status) {
  return switch (status) {
    OrderStatus.newOrder => OrderStatusStyle(
        label: _s.statusNew,
        background: const Color(0xFFFFC107),
        foreground: const Color(0xFF2A2A32),
      ),
    OrderStatus.preparing => OrderStatusStyle(
        label: _s.statusPreparing,
        background: const Color(0xFF052659),
        foreground: const Color(0xFFFFFFFF),
      ),
    OrderStatus.ready => OrderStatusStyle(
        label: _s.statusReady,
        background: const Color(0xFF2E9E5A),
        foreground: const Color(0xFFFFFFFF),
      ),
    OrderStatus.outForDelivery => OrderStatusStyle(
        label: _s.statusOutForDelivery,
        background: const Color(0xFF1565C0),
        foreground: const Color(0xFFFFFFFF),
      ),
    OrderStatus.delivered => OrderStatusStyle(
        label: _s.statusDelivered,
        background: const Color(0xFF5C5C6B),
        foreground: const Color(0xFFFFFFFF),
      ),
    OrderStatus.cancelled => OrderStatusStyle(
        label: _s.statusCancelled,
        background: const Color(0xFFD32F2F),
        foreground: const Color(0xFFFFFFFF),
      ),
    OrderStatus.returnRequested => OrderStatusStyle(
        label: _s.statusReturnRequested,
        background: const Color(0xFFFF9800),
        foreground: const Color(0xFFFFFFFF),
      ),
    OrderStatus.returned => OrderStatusStyle(
        label: _s.statusReturned,
        background: const Color(0xFFE65100),
        foreground: const Color(0xFFFFFFFF),
      ),
    OrderStatus.exchangeRequested => OrderStatusStyle(
        label: _s.statusExchangeRequested,
        background: const Color(0xFF8E24AA),
        foreground: const Color(0xFFFFFFFF),
      ),
    OrderStatus.exchanged => OrderStatusStyle(
        label: _s.statusExchanged,
        background: const Color(0xFF6A1B9A),
        foreground: const Color(0xFFFFFFFF),
      ),
  };
}

String formatOrderPrice(int price) {
  final str = price.toString();
  if (str.length <= 3) return str;
  return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
}
