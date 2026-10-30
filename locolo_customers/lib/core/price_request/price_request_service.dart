import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../mock/home_mock_data.dart';
import '../profile/profile_store.dart';

const int kMaxPriceBidAttempts = 3;

const String kPriceBidRejectHint = 'Increasing price may help you';
const String kPriceBidMaxMessage =
    'You have used all 3 bid chances on this product. Buy at the average listed price for the next 24 hours.';

class PriceBidHistoryEntry {
  const PriceBidHistoryEntry({
    required this.attempt,
    required this.price,
    required this.status,
    required this.at,
    this.note = '',
  });

  final int attempt;
  final int price;
  final String status;
  final DateTime at;
  final String note;

  factory PriceBidHistoryEntry.fromJson(Map<String, dynamic> json) {
    return PriceBidHistoryEntry(
      attempt: (json['attempt'] as num?)?.toInt() ?? 1,
      price: (json['price'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? 'submitted',
      at: DateTime.tryParse(json['at']?.toString() ?? '') ?? DateTime.now(),
      note: json['note']?.toString() ?? '',
    );
  }
}

class PriceRequestItem {
  const PriceRequestItem({
    required this.id,
    required this.requestNumber,
    required this.productId,
    required this.productName,
    required this.listedPrice,
    required this.requestedPrice,
    required this.status,
    required this.bidAttempt,
    this.minPrice,
    this.maxPrice,
    this.customerMessage = '',
    this.maxBidAttempts = kMaxPriceBidAttempts,
    this.bidsRemaining,
    this.rejectCount = 0,
    this.lockedUntil,
    this.acceptedPrice,
    this.acceptedUntil,
    this.approvedPriceActive = false,
    this.bidHistory = const [],
  });

  final String id;
  final String requestNumber;
  final String productId;
  final String productName;
  final int listedPrice;
  final int requestedPrice;
  final int? minPrice;
  final int? maxPrice;
  final String status;
  final int bidAttempt;
  final String customerMessage;
  final int maxBidAttempts;
  final int? bidsRemaining;
  final int rejectCount;
  final DateTime? lockedUntil;
  final int? acceptedPrice;
  final DateTime? acceptedUntil;
  final bool approvedPriceActive;
  final List<PriceBidHistoryEntry> bidHistory;

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';
  bool get isLocked {
    if (status == 'locked') return true;
    if (lockedUntil != null && lockedUntil!.isAfter(DateTime.now())) {
      return true;
    }
    // 3 declines: force listed-only until backend unlocks (24h).
    if (rejectCount >= maxBidAttempts &&
        status != 'accepted' &&
        status != 'cancelled' &&
        status != 'expired') {
      return true;
    }
    return false;
  }

  bool get hasActiveApprovedPrice {
    if (approvedPriceActive && (acceptedPrice ?? requestedPrice) > 0) {
      return true;
    }
    if (!isAccepted) return false;
    if (acceptedUntil == null) return false;
    return acceptedUntil!.isAfter(DateTime.now());
  }

  int get activeApprovedPrice =>
      acceptedPrice ?? (hasActiveApprovedPrice ? requestedPrice : 0);

  /// Cart line still needs user action (delete or accept listed) before checkout.
  bool blocksCartLine(int cartUnitPrice) {
    if (hasActiveApprovedPrice) return false;
    if (isAccepted) return false;
    if (isLocked && cartUnitPrice != listedPrice) return true;
    // Above vendor minimum (or at/above listed) → direct checkout.
    final floor = minPrice;
    if (floor != null && floor > 0 && cartUnitPrice > floor) return false;
    if (cartUnitPrice >= listedPrice) return false;
    if (isPending) return true;
    if (isRejected) return true;
    return false;
  }

  factory PriceRequestItem.fromJson(Map<String, dynamic> json) {
    final history = (json['bidHistory'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => PriceBidHistoryEntry.fromJson(Map<String, dynamic>.from(row)))
        .toList();
    return PriceRequestItem(
      id: json['id']?.toString() ?? '',
      requestNumber: json['requestNumber']?.toString() ?? 'PR',
      productId: json['productId']?.toString() ?? '',
      productName: json['productName']?.toString() ?? 'Product',
      listedPrice: (json['listedPrice'] as num?)?.toInt() ?? 0,
      requestedPrice: (json['requestedPrice'] as num?)?.toInt() ?? 0,
      minPrice: (json['minPrice'] as num?)?.toInt(),
      maxPrice: (json['maxPrice'] as num?)?.toInt(),
      status: json['status']?.toString() ?? 'pending',
      bidAttempt: (json['bidAttempt'] as num?)?.toInt() ?? 1,
      customerMessage: json['customerMessage']?.toString() ?? '',
      maxBidAttempts:
          (json['maxBidAttempts'] as num?)?.toInt() ?? kMaxPriceBidAttempts,
      bidsRemaining: (json['bidsRemaining'] as num?)?.toInt(),
      rejectCount: (json['rejectCount'] as num?)?.toInt() ??
          (json['rejectedCount'] as num?)?.toInt() ??
          0,
      lockedUntil: DateTime.tryParse(json['lockedUntil']?.toString() ?? ''),
      acceptedPrice: (json['acceptedPrice'] as num?)?.toInt(),
      acceptedUntil: DateTime.tryParse(json['acceptedUntil']?.toString() ?? ''),
      approvedPriceActive: json['approvedPriceActive'] == true,
      bidHistory: history,
    );
  }
}

({int min, int max, int listed}) bargainBoundsFor(
  int listedPrice, {
  int? minPrice,
  int? maxPrice,
}) {
  final listed = listedPrice < 1 ? 1 : listedPrice;
  final hasMin = minPrice != null && minPrice > 0;
  final hasMax = maxPrice != null && maxPrice > 0;

  var min = hasMin ? minPrice : (listed * 0.8).round();
  var max = hasMax ? maxPrice : (listed * 1.2).round();

  min = min.clamp(1, listed);
  max = max.clamp(listed, 10000000);

  if (max <= min) {
    min = (listed * 0.8).round().clamp(1, listed);
    max = (listed * 1.2).round().clamp(listed, 10000000);
  }
  if (max <= min && listed > 1) {
    min = (listed - 1).clamp(1, listed);
    max = listed + 1;
  } else if (max <= min) {
    max = min + 1;
  }

  return (min: min, max: max, listed: listed);
}

/// Direct order for any slider price above the vendor minimum.
/// A price request is only needed when [offerPrice] is exactly [minPrice]
/// and that floor is below the average listed price.
bool isInstantCheckoutOffer({
  required int offerPrice,
  required int minPrice,
  required int listedPrice,
}) {
  if (offerPrice > minPrice) return true;
  if (minPrice >= listedPrice) return true;
  return false;
}

double offerPriceToSlider({
  required int offerPrice,
  required int minPrice,
  required int listedPrice,
  required int maxPrice,
}) {
  final offer = offerPrice.clamp(minPrice, maxPrice);
  // Average / listed sits at the center (0.5).
  if (offer <= listedPrice) {
    if (listedPrice <= minPrice) return 0.5;
    return 0.5 * (offer - minPrice) / (listedPrice - minPrice);
  }
  if (maxPrice <= listedPrice) return 0.5;
  return 0.5 + 0.5 * (offer - listedPrice) / (maxPrice - listedPrice);
}

int sliderToOfferPrice({
  required double slider,
  required int minPrice,
  required int listedPrice,
  required int maxPrice,
}) {
  final t = slider.clamp(0.0, 1.0);
  if (t <= 0.5) {
    if (listedPrice <= minPrice) return listedPrice;
    final local = t / 0.5;
    return (minPrice + (listedPrice - minPrice) * local)
        .round()
        .clamp(minPrice, listedPrice);
  }
  if (maxPrice <= listedPrice) return listedPrice;
  final local = (t - 0.5) / 0.5;
  return (listedPrice + (maxPrice - listedPrice) * local)
      .round()
      .clamp(listedPrice, maxPrice);
}

class PriceRequestService {
  PriceRequestService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, String>> _headers() async {
    final deviceId = await DeviceIdStore.get();
    return {
      'Content-Type': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  Future<List<PriceRequestItem>> fetchRequests() async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/price-requests')
        .replace(queryParameters: {'deviceId': deviceId});
    final response = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to load price requests'
            : 'Failed to load price requests',
      );
    }
    return (decoded['data']?['requests'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => PriceRequestItem.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<PriceRequestItem> submit({
    required HomeProduct product,
    required int requestedPrice,
    required int listedPrice,
    int quantity = 1,
  }) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final profile = ProfileStore.instance;
    final vendorId = product.vendorId?.trim() ?? '';
    if (vendorId.isEmpty) {
      throw Exception('This product cannot accept a price request right now.');
    }

    final image =
        product.galleryUrls.isNotEmpty ? product.galleryUrls.first : null;

    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/price-requests');
    final response = await _client
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'productId': product.identity,
            'vendorId': vendorId,
            'shopId': product.shopId ?? '',
            'productName': product.name,
            'imageUrl': image ?? '',
            'listedPrice': listedPrice,
            'requestedPrice': requestedPrice,
            'quantity': quantity,
            'customerName': profile.isSignedIn ? profile.name : 'Customer',
            'customerMobile': profile.isSignedIn ? profile.mobile : '',
            'market': product.market,
          }),
        )
        .timeout(const Duration(seconds: 12));

    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to send price request'
            : 'Failed to send price request',
      );
    }

    final row = Map<String, dynamic>.from(
      decoded['data']?['request'] as Map? ?? {},
    );
    return PriceRequestItem.fromJson(row);
  }

  Future<void> cancelForProduct(String productId) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final encoded = Uri.encodeComponent(productId);
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/customers/price-requests/product/$encoded',
    ).replace(queryParameters: {'deviceId': deviceId});
    final response = await _client
        .delete(uri, headers: await _headers())
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final decoded = jsonDecode(response.body);
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to cancel price request'
            : 'Failed to cancel price request',
      );
    }
  }

  Future<PriceRequestItem?> withdrawPendingToListed(String productId) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final encoded = Uri.encodeComponent(productId);
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/customers/price-requests/product/$encoded/withdraw-listed',
    );
    final response = await _client
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({'deviceId': deviceId}),
        )
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ??
                'Failed to switch to listed price'
            : 'Failed to switch to listed price',
      );
    }
    final row = decoded is Map
        ? Map<String, dynamic>.from(
            (decoded['data']?['request'] as Map?) ?? {},
          )
        : <String, dynamic>{};
    if (row.isEmpty) return null;
    return PriceRequestItem.fromJson(row);
  }
}

class PriceRequestStore extends ChangeNotifier {
  PriceRequestStore._();

  static final PriceRequestStore instance = PriceRequestStore._();

  static const pollInterval = Duration(seconds: 15);

  final PriceRequestService _service = PriceRequestService();
  final List<PriceRequestItem> _items = [];
  bool _ready = false;
  int _watchers = 0;
  Timer? _pollTimer;
  final Map<String, String> _lastStatusByProduct = {};

  bool get isReady => _ready;
  List<PriceRequestItem> get items => List.unmodifiable(_items);

  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    notifyListeners();
    // ignore: unawaited_futures
    refresh(silent: true);
  }

  void startWatching() {
    _watchers++;
    if (_watchers == 1) {
      // ignore: unawaited_futures
      refresh(silent: true);
      _restartPoll();
    }
  }

  void stopWatching() {
    if (_watchers <= 0) return;
    _watchers--;
    if (_watchers == 0) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  void _restartPoll() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(pollInterval, (_) {
      if (_watchers <= 0) return;
      if (!_items.any((item) => item.isPending || item.isRejected || item.isLocked)) {
        return;
      }
      // ignore: unawaited_futures
      refresh(silent: true);
    });
  }

  Future<void> refresh({bool silent = false}) async {
    try {
      final remote = await _service.fetchRequests();
      bool changed = remote.length != _items.length;
      if (!changed) {
        for (var i = 0; i < remote.length; i++) {
          if (remote[i].id != _items[i].id || remote[i].status != _items[i].status) {
            changed = true;
            break;
          }
        }
      }
      for (final item in remote) {
        _lastStatusByProduct[item.productId] = item.status;
      }
      _items
        ..clear()
        ..addAll(remote);
      if (changed || !silent) {
        notifyListeners();
      }
    } catch (_) {
      if (!silent) notifyListeners();
    }
  }

  PriceRequestItem? latestForProduct(String productId) {
    final id = productId.trim();
    for (final item in _items) {
      if (item.productId == id) return item;
    }
    return null;
  }

  bool isLockedToListed(String productId) {
    return latestForProduct(productId)?.isLocked == true;
  }

  int? approvedPriceFor(String productId) {
    final item = latestForProduct(productId);
    if (item == null || !item.hasActiveApprovedPrice) return null;
    final price = item.activeApprovedPrice;
    return price > 0 ? price : null;
  }

  bool hasActiveApprovedPrice(String productId) {
    return approvedPriceFor(productId) != null;
  }

  int rejectedCountFor(String productId) {
    return latestForProduct(productId)?.rejectCount ?? 0;
  }

  int bidsRemainingFor(String productId) {
    final item = latestForProduct(productId);
    if (item == null) return kMaxPriceBidAttempts;
    if (item.isLocked) return 0;
    return item.bidsRemaining ??
        (kMaxPriceBidAttempts - item.rejectCount)
            .clamp(0, kMaxPriceBidAttempts);
  }

  Future<PriceRequestItem> submit({
    required HomeProduct product,
    required int requestedPrice,
    required int listedPrice,
    int quantity = 1,
  }) async {
    final item = await _service.submit(
      product: product,
      requestedPrice: requestedPrice,
      listedPrice: listedPrice,
      quantity: quantity,
    );
    _items.removeWhere((row) => row.productId == item.productId);
    _items.insert(0, item);
    _lastStatusByProduct[item.productId] = item.status;
    notifyListeners();
    if (_watchers > 0) _restartPoll();
    return item;
  }

  Future<void> cancelForProduct(String productId) async {
    try {
      await _service.cancelForProduct(productId);
    } catch (_) {}
    _items.removeWhere(
      (row) =>
          row.productId == productId &&
          (row.isPending || row.isRejected),
    );
    _lastStatusByProduct.remove(productId);
    notifyListeners();
  }

  Future<void> withdrawPendingToListed(String productId) async {
    try {
      final updated = await _service.withdrawPendingToListed(productId);
      if (updated == null || updated.status == 'cancelled') {
        _items.removeWhere((row) => row.productId == productId);
        _lastStatusByProduct.remove(productId);
      } else {
        _items.removeWhere((row) => row.productId == productId);
        _items.insert(0, updated);
        _lastStatusByProduct[productId] = updated.status;
      }
      notifyListeners();
    } catch (_) {
      await refresh(silent: true);
    }
  }
}
