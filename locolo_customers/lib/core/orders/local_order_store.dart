import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';
import '../mock/home_mock_data.dart';

enum LocalOrderStatus {
  placed,
  confirming,
  outForDelivery,
  delivered,
  cancelled,
}

class LocalOrderLine {
  const LocalOrderLine({
    required this.productName,
    required this.price,
    required this.quantity,
    this.productId = '',
    this.vendorId = '',
    this.imageUrl,
    this.category,
  });

  final String productId;
  final String vendorId;
  final String productName;
  final int price;
  final int quantity;
  final String? imageUrl;
  final String? category;

  int get lineTotal => price * quantity;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'vendorId': vendorId,
        'productName': productName,
        'price': price,
        'quantity': quantity,
        'imageUrl': imageUrl,
        'category': category,
      };

  factory LocalOrderLine.fromJson(Map<String, dynamic> json) {
    return LocalOrderLine(
      productId: json['productId']?.toString() ?? '',
      vendorId: json['vendorId']?.toString() ?? '',
      productName: json['productName']?.toString() ?? 'Product',
      price: (json['price'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt().clamp(1, 99) ?? 1,
      imageUrl: json['imageUrl']?.toString(),
      category: json['category']?.toString(),
    );
  }

  factory LocalOrderLine.fromProduct(HomeProduct product, int quantity) {
    return LocalOrderLine(
      productId: product.identity,
      vendorId: product.vendorId ?? '',
      productName: product.name,
      price: product.price,
      quantity: quantity,
      imageUrl:
          product.galleryUrls.isNotEmpty ? product.galleryUrls.first : null,
      category: product.category,
    );
  }
}

class LocalOrder {
  const LocalOrder({
    required this.id,
    required this.lines,
    required this.subtotal,
    required this.placedAt,
    required this.market,
    this.backendId = '',
    this.orderNumber = '',
    this.status = LocalOrderStatus.placed,
    this.paymentMethod = 'cod',
    this.paymentStatus = 'cod',
    this.cancelReason = '',
    this.deliveryAddress = '',
    this.totalAmount,
    this.packingAt,
    this.outForDeliveryAt,
    this.deliveredAt,
    this.cancelledAt,
  });

  /// Display / list id (usually order number).
  final String id;
  /// Mongo ObjectId from Customers Backend (for APIs).
  final String backendId;
  final String orderNumber;
  final List<LocalOrderLine> lines;
  final int subtotal;
  final DateTime placedAt;
  final String market;
  final LocalOrderStatus status;
  final String paymentMethod;
  final String paymentStatus;
  final String cancelReason;
  final String deliveryAddress;
  final int? totalAmount;
  final DateTime? packingAt;
  final DateTime? outForDeliveryAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;

  /// Prefer backend id for API calls.
  String get apiId => backendId.isNotEmpty ? backendId : id;

  int get itemCount =>
      lines.fold<int>(0, (sum, line) => sum + line.quantity);

  int get displayTotal => totalAmount ?? subtotal;

  bool get isPaymentPending =>
      paymentMethod == 'upi' && paymentStatus == 'pending';

  bool get isPaymentVerified =>
      paymentMethod == 'upi' && paymentStatus == 'paid';

  bool get isCancelled => status == LocalOrderStatus.cancelled;

  bool get isDelivered => status == LocalOrderStatus.delivered;

  /// Customer-facing badge: until admin moves past placed, always "Order placed".
  String get statusLabel {
    final s = AppStrings(LocaleController.instance.language);
    return switch (status) {
      LocalOrderStatus.placed => s.orderStatusPlaced,
      LocalOrderStatus.confirming => s.orderStatusConfirming,
      LocalOrderStatus.outForDelivery => s.orderStatusOutForDelivery,
      LocalOrderStatus.delivered => s.orderStatusDelivered,
      LocalOrderStatus.cancelled => s.orderStatusCancelled,
    };
  }

  Map<String, dynamic> toJson() => {
        'id': backendId.isNotEmpty ? backendId : id,
        'orderNumber': orderNumber.isNotEmpty ? orderNumber : id,
        'backendId': backendId,
        'lines': lines.map((line) => line.toJson()).toList(),
        'subtotal': subtotal,
        'placedAt': placedAt.toIso8601String(),
        'market': market,
        'status': status.name,
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentStatus,
        'cancelReason': cancelReason,
        'deliveryAddress': deliveryAddress,
        'totalAmount': totalAmount,
        'packingAt': packingAt?.toIso8601String(),
        'outForDeliveryAt': outForDeliveryAt?.toIso8601String(),
        'deliveredAt': deliveredAt?.toIso8601String(),
        'cancelledAt': cancelledAt?.toIso8601String(),
      };

  factory LocalOrder.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? 'placed';
    final status = switch (statusName) {
      'confirming' => LocalOrderStatus.confirming,
      'out_for_delivery' || 'outForDelivery' => LocalOrderStatus.outForDelivery,
      'delivered' => LocalOrderStatus.delivered,
      'cancelled' => LocalOrderStatus.cancelled,
      _ => LocalOrderStatus.placed,
    };
    final lines = (json['lines'] as List<dynamic>? ??
            json['items'] as List<dynamic>? ??
            [])
        .whereType<Map>()
        .map((row) {
          final map = Map<String, dynamic>.from(row);
          return LocalOrderLine(
            productId: map['productId']?.toString() ?? '',
            vendorId: map['vendorId']?.toString() ?? '',
            productName:
                map['productName']?.toString() ?? map['name']?.toString() ?? 'Product',
            price: (map['price'] as num?)?.toInt() ?? 0,
            quantity: (map['quantity'] as num?)?.toInt().clamp(1, 99) ?? 1,
            imageUrl: ApiConfig.resolveMediaUrl(map['imageUrl']?.toString()) ??
                map['imageUrl']?.toString(),
            category: map['category']?.toString(),
          );
        })
        .toList();

    final ts = json['statusTimestamps'];
    final tsMap = ts is Map ? Map<String, dynamic>.from(ts) : <String, dynamic>{};

    DateTime? parseTs(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    final created =
        DateTime.tryParse(
              json['placedAt']?.toString() ??
                  json['createdAt']?.toString() ??
                  '',
            ) ??
            DateTime.now();

    final mongoId = json['id']?.toString() ?? json['backendId']?.toString() ?? '';
    final number = json['orderNumber']?.toString() ?? '';
    final displayId = number.isNotEmpty
        ? number
        : (mongoId.isNotEmpty ? mongoId : 'ORD-1');

    return LocalOrder(
      id: displayId,
      backendId: mongoId,
      orderNumber: number.isNotEmpty ? number : displayId,
      lines: lines,
      subtotal: (json['subtotal'] as num?)?.toInt() ?? 0,
      placedAt: parseTs(tsMap['placedAt']) ?? created,
      market: json['market']?.toString() ?? 'Aminabad, Lucknow',
      status: status,
      paymentMethod: json['paymentMethod']?.toString() ?? 'cod',
      paymentStatus: json['paymentStatus']?.toString() ?? 'cod',
      cancelReason: json['cancelReason']?.toString() ?? '',
      deliveryAddress: json['deliveryAddress']?.toString() ?? '',
      totalAmount: (json['totalAmount'] as num?)?.toInt(),
      packingAt: parseTs(tsMap['packingAt']) ?? parseTs(json['packingAt']),
      outForDeliveryAt: parseTs(tsMap['outForDeliveryAt']) ??
          parseTs(json['outForDeliveryAt']),
      deliveredAt:
          parseTs(tsMap['deliveredAt']) ?? parseTs(json['deliveredAt']),
      cancelledAt:
          parseTs(tsMap['cancelledAt']) ?? parseTs(json['cancelledAt']),
    );
  }
}

/// Catalog cart orders from Customers Backend (local cache fallback).
class LocalOrderStore extends ChangeNotifier {
  LocalOrderStore._();

  static final LocalOrderStore instance = LocalOrderStore._();

  static const _storageKey = 'lane_cart_local_orders_v1';

  final List<LocalOrder> _orders = [];
  bool _ready = false;
  bool _usingLiveData = false;

  bool get isReady => _ready;
  bool get usingLiveData => _usingLiveData;
  List<LocalOrder> get orders => List.unmodifiable(_orders);
  bool get isEmpty => _orders.isEmpty;

  LocalOrder? findByAnyId(String orderId) {
    final needle = orderId.trim();
    if (needle.isEmpty) return null;
    for (final order in _orders) {
      if (order.id == needle ||
          order.orderNumber == needle ||
          order.backendId == needle ||
          order.apiId == needle) {
        return order;
      }
    }
    return null;
  }

  Future<void> init() async {
    if (_ready) return;
    await _loadLocal();
    _ready = true;
    notifyListeners();
    // ignore: unawaited_futures
    refreshFromBackend();
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _orders.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final row in decoded.whereType<Map>()) {
            _orders.add(LocalOrder.fromJson(Map<String, dynamic>.from(row)));
          }
        }
      } catch (_) {
        _orders.clear();
      }
    }
  }

  Future<void> refreshFromBackend() async {
    try {
      await ApiConfig.resolve();
      final deviceId = await DeviceIdStore.get();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/cart-orders')
          .replace(queryParameters: {'deviceId': deviceId});
      final response = await http
          .get(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'X-Device-Id': deviceId,
            },
          )
          .timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? 'Failed to load orders'
              : 'Failed to load orders',
        );
      }

      final remote = (decoded['data']?['orders'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((row) => LocalOrder.fromJson(Map<String, dynamic>.from(row)))
          .toList();

      _orders
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      await _persist();
      notifyListeners();
    } catch (_) {
      _usingLiveData = false;
      notifyListeners();
    }
  }

  Future<LocalOrder> placeFromCart({
    required List<LocalOrderLine> lines,
    required int subtotal,
    required String market,
  }) async {
    final order = LocalOrder(
      id: 'ORD-${1000 + _orders.length}',
      lines: List.unmodifiable(lines),
      subtotal: subtotal,
      placedAt: DateTime.now(),
      market: market,
      status: LocalOrderStatus.confirming,
    );
    _orders.insert(0, order);
    await _persist();
    notifyListeners();
    return order;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(_orders.map((item) => item.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }
}
