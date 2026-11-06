import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../brand/app_brand.dart';
import '../config/app_config.dart';
import '../enquiry/enquiry_cart_product.dart';
import '../mock/home_mock_data.dart';
import '../orders/local_order_store.dart';
import '../price_request/price_request_service.dart';
import '../profile/profile_store.dart';
import 'cart_service.dart';

class CheckoutChargeLine {
  const CheckoutChargeLine({
    required this.label,
    required this.amount,
    this.scope = 'universal',
  });

  final String label;
  final int amount;
  final String scope;

  factory CheckoutChargeLine.fromJson(Map<String, dynamic> json) {
    return CheckoutChargeLine(
      label: json['label']?.toString() ?? 'Charge',
      amount: (json['computedAmount'] as num?)?.round() ??
          (json['amountInr'] as num?)?.round() ??
          0,
      scope: json['scope']?.toString() ?? 'universal',
    );
  }
}

class CartItem {
  const CartItem({
    required this.product,
    required this.quantity,
  });

  final HomeProduct product;
  final int quantity;

  int get lineTotal => product.price * quantity;

  CartItem copyWith({HomeProduct? product, int? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      product: HomeProduct.fromJson(
        Map<String, dynamic>.from(json['product'] as Map? ?? {}),
      ),
      quantity: (json['quantity'] as num?)?.toInt().clamp(1, 99) ?? 1,
    );
  }
}

/// Shopping cart synced with Customers Backend (local cache + API).
///
/// Local mutations are authoritative while in flight. Backend sync coalesces
/// rapid edits (dirty flag) and ignores stale PUT/GET responses (revision).
class CartStore extends ChangeNotifier {
  CartStore._();

  static final CartStore instance = CartStore._();

  static const _storageKey = 'lane_cart_cart_v1';
  static const _syncDebounce = Duration(milliseconds: 180);

  final CartService _service = CartService();
  final List<CartItem> _items = [];
  bool _ready = false;
  bool _syncing = false;
  bool _dirty = false;
  bool _checkoutInProgress = false;
  bool _usingLiveData = false;
  int _revision = 0;
  String? _lastError;
  Timer? _syncDebounceTimer;
  Completer<void>? _syncWaiters;
  Future<void>? _drainFuture;

  bool get isReady => _ready;
  bool get isSyncing => _syncing;
  bool get usingLiveData => _usingLiveData;
  String? get lastError => _lastError;
  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get lineCount => _items.length;
  bool get hasEnquiryItems => _items.any(
        (item) => EnquiryCartProduct.isEnquiryProductId(item.product.id),
      );

  int get itemCount =>
      _items.fold<int>(0, (sum, item) => sum + item.quantity);

  int get subtotal =>
      _items.fold<int>(0, (sum, item) => sum + item.lineTotal);

  int get itemsTotal => subtotal;

  int? _quotedSubtotal;
  final List<CheckoutChargeLine> _checkoutCharges = [];
  bool _quoteLoading = false;
  String _appliedCouponCode = '';
  int _couponDiscount = 0;
  String? _couponError;
  bool _couponApplying = false;
  bool _freeDeliveryFromQuote = false;
  String? _deliveryWaivedReason;
  int _firstOrdersFreeRemaining = 0;

  List<CheckoutChargeLine> get checkoutCharges =>
      List.unmodifiable(_checkoutCharges);
  bool get quoteLoading => _quoteLoading;
  int get displaySubtotal => _quotedSubtotal ?? itemsTotal;

  String get appliedCouponCode => _appliedCouponCode;
  int get couponDiscount => _couponDiscount;
  String? get couponError => _couponError;
  bool get couponApplying => _couponApplying;
  bool get hasCoupon =>
      _appliedCouponCode.isNotEmpty && _couponDiscount > 0;

  int get platformFee => _checkoutCharges
      .where((row) => row.scope == 'universal')
      .fold<int>(0, (sum, row) => sum + row.amount);

  int get otherCharges => _checkoutCharges
      .where((row) => row.scope == 'category')
      .fold<int>(0, (sum, row) => sum + row.amount);

  int get extraChargesTotal {
    final fromQuote =
        _checkoutCharges.fold<int>(0, (sum, row) => sum + row.amount);
    if (fromQuote > 0 || _quotedSubtotal != null) return fromQuote;
    return fallbackDeliveryCharge;
  }

  int get fallbackDeliveryCharge {
    final sub = displaySubtotal;
    if (sub <= 0) return 0;
    if (sub >= AppConfig.freeDeliveryMinSubtotal) return 0;
    if (itemCount >= AppConfig.freeDeliveryMinItems) return 0;
    return AppConfig.deliveryFeeInr;
  }

  bool get qualifiesForFreeDelivery =>
      displaySubtotal >= AppConfig.freeDeliveryMinSubtotal ||
      itemCount >= AppConfig.freeDeliveryMinItems;

  bool get showFreeDelivery {
    if (displaySubtotal <= 0) return false;
    final hasDeliveryCharge = _checkoutCharges.any(
      (row) => row.label.toLowerCase().contains('delivery'),
    );
    if (hasDeliveryCharge) return false;
    if (_quotedSubtotal != null) return _freeDeliveryFromQuote;
    return qualifiesForFreeDelivery;
  }

  String? get deliveryWaivedReason => _deliveryWaivedReason;
  int get firstOrdersFreeRemaining => _firstOrdersFreeRemaining;
  int get freeDeliveryItemsRemaining {
    if (showFreeDelivery) return 0;
    return (AppConfig.freeDeliveryMinItems - itemCount)
        .clamp(0, AppConfig.freeDeliveryMinItems);
  }

  void _applyQuoteFields(Map<String, dynamic> quote) {
    _quotedSubtotal = (quote['subtotal'] as num?)?.round();
    _couponDiscount = (quote['couponDiscount'] as num?)?.round() ?? 0;
    _freeDeliveryFromQuote = quote['freeDelivery'] == true;
    _deliveryWaivedReason = quote['deliveryWaivedReason']?.toString();
    _firstOrdersFreeRemaining =
        (quote['firstOrdersFreeRemaining'] as num?)?.round() ?? 0;
    _checkoutCharges
      ..clear()
      ..addAll(
        (quote['charges'] as List<dynamic>? ?? [])
            .whereType<Map>()
            .map(
              (row) => CheckoutChargeLine.fromJson(
                Map<String, dynamic>.from(row),
              ),
            )
            .where((row) => row.amount > 0),
      );
  }

  int get orderTotal {
    final afterDiscount = displaySubtotal - couponDiscount;
    return (afterDiscount < 0 ? 0 : afterDiscount) + extraChargesTotal;
  }

  Future<void> init() async {
    if (_ready) return;
    await _loadLocal();
    _ready = true;
    notifyListeners();
    // Pull server cart in background (keeps UI snappy).
    // ignore: unawaited_futures
    refreshFromBackend();
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _items.clear();
    _checkoutCharges.clear();
    _quotedSubtotal = null;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final row in decoded.whereType<Map>()) {
            final item = CartItem.fromJson(Map<String, dynamic>.from(row));
            if (item.quantity > 0 && item.product.canAddToCart) {
              _items.add(item);
            }
          }
        }
      } catch (_) {
        _items.clear();
        _checkoutCharges.clear();
        _quotedSubtotal = null;
      }
    }
  }

  Future<void> refreshFromBackend() async {
    if (_checkoutInProgress || _syncing || _dirty) return;

    final epoch = _revision;
    try {
      final remote = await _service.fetchCart();
      if (_checkoutInProgress ||
          _syncing ||
          _dirty ||
          epoch != _revision) {
        // Local cart changed while GET was in flight — keep local.
        return;
      }
      _items
        ..clear()
        ..addAll(remote.where((item) => item.product.canAddToCart));
      _usingLiveData = true;
      _lastError = null;
      await _persistLocal();
      notifyListeners();
      // ignore: unawaited_futures
      refreshCheckoutQuote();
    } catch (error) {
      _usingLiveData = false;
      _lastError = error.toString();
      notifyListeners();
    }
  }

  bool contains(HomeProduct product) {
    return _items.any((item) => item.product.identity == product.identity);
  }

  int quantityOf(HomeProduct product) {
    final match = _items.where(
      (item) => item.product.identity == product.identity,
    );
    if (match.isEmpty) return 0;
    return match.first.quantity;
  }

  Future<void> add(HomeProduct product, {int quantity = 1}) async {
    if (!ProfileStore.instance.isSignedIn) return;
    if (!product.canAddToCart) return;
    final qty = quantity.clamp(1, 99);
    final index = _items.indexWhere(
      (item) => item.product.identity == product.identity,
    );
    if (index >= 0) {
      final next = (_items[index].quantity + qty).clamp(1, 99);
      // Replace product snapshot so bid/listed price updates apply.
      _items[index] = CartItem(product: product, quantity: next);
    } else {
      _items.insert(0, CartItem(product: product, quantity: qty));
    }
    await _commitLocalChange();
  }

  /// Replace product row (e.g. bid price) without increasing quantity.
  Future<void> upsertProduct(HomeProduct product, {int? quantity}) async {
    if (!ProfileStore.instance.isSignedIn) return;
    if (!product.canAddToCart) return;
    final index = _items.indexWhere(
      (item) => item.product.identity == product.identity,
    );
    if (index >= 0) {
      _items[index] = CartItem(
        product: product,
        quantity: quantity ?? _items[index].quantity,
      );
    } else {
      _items.insert(
        0,
        CartItem(product: product, quantity: (quantity ?? 1).clamp(1, 99)),
      );
    }
    await _commitLocalChange();
  }

  Future<void> setQuantity(HomeProduct product, int quantity) async {
    final index = _items.indexWhere(
      (item) => item.product.identity == product.identity,
    );
    if (index < 0) return;

    if (quantity <= 0) {
      _items.removeAt(index);
      await _commitLocalChange();
      // ignore: unawaited_futures
      PriceRequestStore.instance.cancelForProduct(product.identity);
      return;
    }
    _items[index] = _items[index].copyWith(
      quantity: quantity.clamp(1, 99),
    );
    await _commitLocalChange();
  }

  Future<void> increment(HomeProduct product) async {
    final index = _items.indexWhere(
      (item) => item.product.identity == product.identity,
    );
    if (index < 0) {
      await add(product);
      return;
    }
    final next = (_items[index].quantity + 1).clamp(1, 99);
    _items[index] = _items[index].copyWith(quantity: next);
    await _commitLocalChange();
  }

  Future<void> decrement(HomeProduct product) async {
    final index = _items.indexWhere(
      (item) => item.product.identity == product.identity,
    );
    if (index < 0) return;
    final next = _items[index].quantity - 1;
    if (next <= 0) {
      _items.removeAt(index);
      await _commitLocalChange();
      // ignore: unawaited_futures
      PriceRequestStore.instance.cancelForProduct(product.identity);
      return;
    }
    _items[index] = _items[index].copyWith(quantity: next);
    await _commitLocalChange();
  }

  Future<void> remove(HomeProduct product) async {
    _items.removeWhere((item) => item.product.identity == product.identity);
    await _commitLocalChange();
    // ignore: unawaited_futures
    PriceRequestStore.instance.cancelForProduct(product.identity);
  }

  Future<void> clear({bool syncRemote = true}) async {
    _items.clear();
    _checkoutCharges.clear();
    _quotedSubtotal = null;
    _appliedCouponCode = '';
    _couponDiscount = 0;
    _couponError = null;
    _revision++;
    await _persistLocal();
    notifyListeners();
    if (syncRemote) {
      _dirty = true;
      await _scheduleSync();
    } else {
      _dirty = false;
    }
  }

  /// Clears cart when the signed-in customer changes (logout / account switch).
  Future<void> resetForSessionChange() async {
    _syncDebounceTimer?.cancel();
    _syncDebounceTimer = null;
    final waiters = _syncWaiters;
    if (waiters != null && !waiters.isCompleted) {
      waiters.complete();
    }
    _syncWaiters = null;
    _drainFuture = null;
    _checkoutInProgress = false;
    _syncing = false;
    _dirty = false;
    _lastError = null;
    _items.clear();
    _checkoutCharges.clear();
    _quotedSubtotal = null;
    _appliedCouponCode = '';
    _couponDiscount = 0;
    _couponError = null;
    _revision++;
    await _persistLocal();
    notifyListeners();

    try {
      await _service.deleteCart();
      _usingLiveData = true;
    } catch (_) {
      _usingLiveData = false;
      try {
        await _service.syncCart(
          items: const [],
          customerName: 'Customer',
          customerMobile: '',
          market: AppBrand.market,
        );
        _usingLiveData = true;
      } catch (_) {
        // Local cart is already empty; server may clear on next sync.
      }
    }
    notifyListeners();
  }

  /// Places order on Customers Backend and clears cart.
  Future<Map<String, dynamic>> placeOrder({
    String paymentMethod = 'cod',
    String paymentStatus = 'cod',
    String? paymentDetail,
    String? paymentTransactionId,
    String? deliveryAddress,
    int? platformFee,
    int? otherCharges,
    String? couponCode,
  }) async {
    if (_items.isEmpty) {
      throw Exception('Cart is empty');
    }

    // Best-effort flush; checkout uses local cart if sync is slow/down.
    try {
      await _scheduleSync().timeout(const Duration(seconds: 12));
    } catch (_) {
      // Proceed with local items — checkout API is authoritative.
    }

    _checkoutInProgress = true;
    _syncing = true;
    _dirty = false;
    _revision++;
    notifyListeners();

    try {
      final profile = ProfileStore.instance;
      final order = await _service.checkout(
        items: List<CartItem>.from(_items),
        customerName: profile.isSignedIn ? profile.name : 'Customer',
        customerMobile: profile.isSignedIn ? profile.mobile : '',
        market: AppBrand.market,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus,
        paymentDetail: paymentDetail,
        paymentTransactionId: paymentTransactionId,
        deliveryAddress: deliveryAddress,
        platformFee: 0,
        otherCharges: 0,
        couponCode: couponCode ?? _appliedCouponCode,
      );
      _items.clear();
      _checkoutCharges.clear();
      _quotedSubtotal = null;
      _appliedCouponCode = '';
      _couponDiscount = 0;
      _couponError = null;
      _revision++;
      _dirty = false;
      _usingLiveData = true;
      _lastError = null;
      await _persistLocal();
      // ignore: unawaited_futures
      LocalOrderStore.instance.refreshFromBackend();
      return order;
    } catch (error) {
      _lastError = error.toString();
      rethrow;
    } finally {
      _checkoutInProgress = false;
      _syncing = false;
      notifyListeners();
    }
  }

  Future<void> applyCoupon(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) {
      _couponError = 'Enter a coupon code';
      notifyListeners();
      return;
    }
    if (_items.isEmpty || _checkoutInProgress) return;

    _couponApplying = true;
    _couponError = null;
    notifyListeners();
    try {
      final quote = await _service.fetchCheckoutQuote(couponCode: trimmed);
      if (_checkoutInProgress || _items.isEmpty) return;
      _applyQuoteFields(quote);
      _appliedCouponCode =
          quote['couponCode']?.toString().trim().toUpperCase() ?? trimmed;
      if (_couponDiscount <= 0 || _appliedCouponCode.isEmpty) {
        _appliedCouponCode = '';
        _couponDiscount = 0;
        throw Exception('Coupon does not apply to this order');
      }
      _couponError = null;
      _lastError = null;
    } catch (error) {
      _appliedCouponCode = '';
      _couponDiscount = 0;
      final raw = error.toString().replaceFirst('Exception: ', '');
      _couponError = raw.isNotEmpty ? raw : 'Invalid coupon';
      // Refresh quote without coupon so totals stay correct.
      await refreshCheckoutQuote();
    } finally {
      _couponApplying = false;
      notifyListeners();
    }
  }

  Future<void> clearCoupon() async {
    _appliedCouponCode = '';
    _couponDiscount = 0;
    _couponError = null;
    notifyListeners();
    await refreshCheckoutQuote();
  }

  Future<void> refreshCheckoutQuote() async {
    if (_items.isEmpty) {
      _checkoutCharges.clear();
      _quotedSubtotal = null;
      _appliedCouponCode = '';
      _couponDiscount = 0;
      _couponError = null;
      _freeDeliveryFromQuote = false;
      _deliveryWaivedReason = null;
      _firstOrdersFreeRemaining = 0;
      notifyListeners();
      return;
    }
    if (_checkoutInProgress) return;

    _quoteLoading = true;
    notifyListeners();
    try {
      final quote = await _service.fetchCheckoutQuote(
        couponCode: _appliedCouponCode.isEmpty ? null : _appliedCouponCode,
      );
      if (_checkoutInProgress || _items.isEmpty) return;
      _applyQuoteFields(quote);
      final quotedCode =
          quote['couponCode']?.toString().trim().toUpperCase() ?? '';
      if (_appliedCouponCode.isNotEmpty &&
          (quotedCode.isEmpty || _couponDiscount <= 0)) {
        _appliedCouponCode = '';
        _couponDiscount = 0;
      } else if (quotedCode.isNotEmpty) {
        _appliedCouponCode = quotedCode;
      }
      _lastError = null;
    } catch (error) {
      // If applied coupon became invalid (e.g. cart below min), drop it.
      if (_appliedCouponCode.isNotEmpty) {
        _appliedCouponCode = '';
        _couponDiscount = 0;
        _couponError = error.toString().replaceFirst('Exception: ', '');
        try {
          final quote = await _service.fetchCheckoutQuote();
          if (_checkoutInProgress || _items.isEmpty) return;
          _applyQuoteFields(quote);
        } catch (_) {
          _checkoutCharges.clear();
          _quotedSubtotal = null;
          _freeDeliveryFromQuote = false;
          _deliveryWaivedReason = null;
          _firstOrdersFreeRemaining = 0;
        }
      } else {
        _checkoutCharges.clear();
        _quotedSubtotal = null;
        _freeDeliveryFromQuote = false;
        _deliveryWaivedReason = null;
        _firstOrdersFreeRemaining = 0;
        _lastError = error.toString();
      }
    } finally {
      _quoteLoading = false;
      notifyListeners();
    }
  }

  Future<void> _commitLocalChange() async {
    _revision++;
    _dirty = true;
    // Drop stale quote so order total follows the new cart prices immediately.
    _quotedSubtotal = null;
    await _persistLocal();
    notifyListeners();
    // Sync first so checkout quote matches server cart.
    // ignore: unawaited_futures
    _scheduleSync().then((_) => refreshCheckoutQuote());
  }

  /// Debounce rapid taps into one sync drain; callers can await final flush.
  ///
  /// On network failure [_runDrainLoop] keeps `_dirty` true for a later retry
  /// but must NOT tight-loop here — that left `isSyncing` stuck forever and
  /// froze Place order / quantity buttons.
  Future<void> _scheduleSync() {
    _dirty = true;
    _syncDebounceTimer?.cancel();
    final waiters = _syncWaiters ??= Completer<void>();
    _syncDebounceTimer = Timer(_syncDebounce, () async {
      try {
        await _drainSync();
      } catch (_) {
        // Errors are stored on _lastError inside the drain loop.
      } finally {
        if (!waiters.isCompleted) waiters.complete();
        if (identical(_syncWaiters, waiters)) {
          _syncWaiters = null;
        }
      }
    });
    return waiters.future;
  }

  Future<void> _drainSync() async {
    if (_checkoutInProgress) return;

    if (_drainFuture != null) {
      await _drainFuture;
      return;
    }

    final future = _runDrainLoop();
    _drainFuture = future;
    try {
      await future;
    } finally {
      if (identical(_drainFuture, future)) {
        _drainFuture = null;
      }
    }
  }

  Future<void> _runDrainLoop() async {
    if (_checkoutInProgress) return;

    _syncing = true;
    notifyListeners();
    try {
      while (_dirty && !_checkoutInProgress) {
        _dirty = false;
        final epoch = _revision;
        final snapshot = List<CartItem>.from(_items);
        try {
          final profile = ProfileStore.instance;
          final remote = await _service.syncCart(
            items: snapshot,
            customerName: profile.isSignedIn ? profile.name : 'Customer',
            customerMobile: profile.isSignedIn ? profile.mobile : '',
            market: AppBrand.market,
          );
          if (_checkoutInProgress || epoch != _revision) {
            if (!_checkoutInProgress && epoch != _revision) {
              _dirty = true;
            }
            continue;
          }
          _items
            ..clear()
            ..addAll(remote.where((item) => item.product.canAddToCart));
          _usingLiveData = true;
          _lastError = null;
          await _persistLocal();
          // ignore: unawaited_futures
          refreshCheckoutQuote();
        } catch (error) {
          _usingLiveData = false;
          _lastError = error.toString();
          // Keep dirty so the next user action retries; avoid tight error loops.
          _dirty = true;
          break;
        }
      }
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<void> _persistLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(_items.map((item) => item.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }
}
