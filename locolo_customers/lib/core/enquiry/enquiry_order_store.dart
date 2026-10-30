import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';
import '../mock/enquiry_mock_data.dart';
import 'enquiry_order_service.dart';

/// A placed order tied to a single enquiry — separate from the regular cart.
class EnquiryOrder {
  const EnquiryOrder({
    required this.id,
    required this.enquiryId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.market,
    required this.placedAt,
    this.enquiryNumber,
    this.photoPath,
    this.customerName,
    this.customerMobile,
    this.deliveryNote,
    this.status = 'placed',
  });

  final String id;
  final String enquiryId;
  final String? enquiryNumber;
  final String productName;
  final int price;
  final int quantity;
  final String market;
  final DateTime placedAt;
  final String? photoPath;
  final String? customerName;
  final String? customerMobile;
  final String? deliveryNote;
  final String status;

  int get lineTotal => price * quantity;

  String get statusLabel {
    final s = AppStrings(LocaleController.instance.language);
    return switch (status) {
      'confirming' => s.enquiryOrderStatusConfirming,
      'out_for_delivery' => s.orderStatusOutForDelivery,
      'delivered' => s.orderStatusDelivered,
      'cancelled' => s.orderStatusCancelled,
      _ => s.enquiryOrderStatusPending,
    };
  }

  bool get isApproved =>
      status == 'confirming' ||
      status == 'out_for_delivery' ||
      status == 'delivered';

  bool get isPendingApproval => status == 'placed';

  bool get isTrackable =>
      status != 'cancelled' && status != 'delivered';

  bool matchesEnquiryRef(String enquiryRef) {
    final target = enquiryRef.trim();
    if (target.isEmpty) return false;
    final targetNorm = target.replaceFirst(RegExp(r'^#'), '').toLowerCase();
    final ids = [
      enquiryId,
      if (enquiryNumber != null) enquiryNumber!,
    ];
    for (final id in ids) {
      final value = id.trim();
      if (value.isEmpty) continue;
      if (value == target) return true;
      final norm = value.replaceFirst(RegExp(r'^#'), '').toLowerCase();
      if (norm == targetNorm) return true;
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'enquiryId': enquiryId,
        'enquiryNumber': enquiryNumber,
        'productName': productName,
        'price': price,
        'quantity': quantity,
        'market': market,
        'placedAt': placedAt.toIso8601String(),
        'photoPath': photoPath,
        'customerName': customerName,
        'customerMobile': customerMobile,
        'deliveryNote': deliveryNote,
        'status': status,
      };

  factory EnquiryOrder.fromJson(Map<String, dynamic> json) {
    return EnquiryOrder(
      id: json['id']?.toString() ?? 'EO-1',
      enquiryId: json['enquiryId']?.toString() ?? '',
      enquiryNumber: json['enquiryNumber']?.toString(),
      productName: json['productName']?.toString() ?? 'Enquiry product',
      price: (json['price'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt().clamp(1, 99) ?? 1,
      market: json['market']?.toString() ?? 'Aminabad, Lucknow',
      placedAt:
          DateTime.tryParse(json['placedAt']?.toString() ?? '') ??
              DateTime.now(),
      photoPath: json['photoPath']?.toString(),
      customerName: json['customerName']?.toString(),
      customerMobile: json['customerMobile']?.toString(),
      deliveryNote: json['deliveryNote']?.toString(),
      status: json['status']?.toString() ?? 'placed',
    );
  }
}

/// Enquiry orders synced with Customers Backend.
class EnquiryOrderStore extends ChangeNotifier {
  EnquiryOrderStore._();

  static final EnquiryOrderStore instance = EnquiryOrderStore._();

  static const _storageKey = 'lane_cart_enquiry_orders_v1';
  static const pollInterval = Duration(seconds: 12);

  final EnquiryOrderService _service = EnquiryOrderService();
  final List<EnquiryOrder> _orders = [];
  bool _ready = false;
  bool _usingLiveData = false;
  int _watchers = 0;
  String? _focusedEnquiryId;
  Timer? _pollTimer;

  bool get isReady => _ready;
  bool get usingLiveData => _usingLiveData;
  bool get isWatching => _watchers > 0;
  List<EnquiryOrder> get orders => List.unmodifiable(_orders);

  bool get hasPendingApproval =>
      _orders.any((order) => order.isPendingApproval);

  bool get needsPolling =>
      _watchers > 0 &&
      (hasPendingApproval ||
          _focusedEnquiryId != null ||
          _orders.any((order) => order.isTrackable));

  Future<void> init() async {
    if (_ready) return;
    await _loadLocal();
    _ready = true;
    notifyListeners();
    // ignore: unawaited_futures
    refreshFromBackend(silent: true);
  }

  void startWatching() {
    _watchers++;
    if (_watchers == 1) {
      // ignore: unawaited_futures
      refreshFromBackend(silent: true);
      _restartPollTimer();
    }
  }

  void stopWatching() {
    if (_watchers <= 0) return;
    _watchers--;
    if (_watchers == 0) {
      _focusedEnquiryId = null;
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  void focusEnquiry(String? enquiryId) {
    _focusedEnquiryId = enquiryId?.trim().isEmpty == true ? null : enquiryId;
    if (_watchers > 0) _restartPollTimer();
  }

  void pausePolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void resumePolling() {
    if (_watchers > 0) _restartPollTimer();
  }

  Future<void> pollNow({bool silent = true}) {
    return refreshFromBackend(silent: silent);
  }

  void _restartPollTimer() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(pollInterval, (_) {
      if (_watchers <= 0) return;
      if (!needsPolling) return;
      // ignore: unawaited_futures
      refreshFromBackend(silent: true);
    });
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
            _orders.add(
              EnquiryOrder.fromJson(Map<String, dynamic>.from(row)),
            );
          }
        }
      } catch (_) {
        _orders.clear();
      }
    }
  }

  Future<void> refreshFromBackend({bool silent = false}) async {
    try {
      final remote = await _service.fetchOrders();
      _orders
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      await _persist();
      notifyListeners();
    } catch (_) {
      _usingLiveData = false;
      if (!silent) notifyListeners();
    }
  }

  bool hasOrderForEnquiry(String enquiryId) {
    return orderForEnquiry(enquiryId) != null;
  }

  EnquiryOrder? orderForEnquiry(String enquiryId) {
    for (final order in _orders) {
      if (order.status == 'cancelled') continue;
      if (order.matchesEnquiryRef(enquiryId)) return order;
    }
    return null;
  }

  Future<EnquiryOrder> place({
    required EnquiryItem enquiry,
    required int quantity,
    String? customerName,
    String? customerMobile,
    String? deliveryNote,
  }) async {
    final order = await _service.place(
      enquiry: enquiry,
      quantity: quantity,
      customerName: customerName,
      customerMobile: customerMobile,
      deliveryNote: deliveryNote,
    );
    _orders.removeWhere(
      (item) =>
          item.matchesEnquiryRef(enquiry.id) ||
          item.enquiryId == order.enquiryId,
    );
    _orders.insert(0, order);
    _usingLiveData = true;
    await _persist();
    notifyListeners();
    if (_watchers > 0) _restartPollTimer();
    return order;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(_orders.map((item) => item.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }
}
