import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mock/home_mock_data.dart';
import '../profile/profile_store.dart';
import 'wishlist_service.dart';

/// Wishlist synced with Customers Backend (device-scoped).
class WishlistStore extends ChangeNotifier {
  WishlistStore._();

  static final WishlistStore instance = WishlistStore._();

  static const _storageKey = 'lane_cart_wishlist_v1';

  final WishlistService _service = WishlistService();
  final List<HomeProduct> _items = [];
  bool _ready = false;
  bool _usingLiveData = false;

  bool get isReady => _ready;
  bool get usingLiveData => _usingLiveData;
  List<HomeProduct> get items => List.unmodifiable(_items);
  int get count => _items.length;
  bool get isEmpty => _items.isEmpty;

  Future<void> init() async {
    if (_ready) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _items.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final row in decoded.whereType<Map>()) {
            _items.add(HomeProduct.fromJson(Map<String, dynamic>.from(row)));
          }
        }
      } catch (_) {
        _items.clear();
      }
    }
    _ready = true;
    notifyListeners();
    // ignore: unawaited_futures
    refreshFromBackend();
  }

  Future<void> refreshFromBackend() async {
    try {
      final remote = await _service.fetchWishlist();
      _items
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      await _persist();
      notifyListeners();
    } catch (_) {
      _usingLiveData = false;
    }
  }

  bool contains(HomeProduct product) {
    return _items.any((item) => item.identity == product.identity);
  }

  bool containsId(String identity) {
    return _items.any((item) => item.identity == identity);
  }

  Future<bool> toggle(HomeProduct product) async {
    final exists = contains(product);
    if (!exists && !ProfileStore.instance.isSignedIn) {
      return false;
    }

    if (exists) {
      _items.removeWhere((item) => item.identity == product.identity);
    } else {
      _items.insert(0, product);
    }
    await _persist();
    notifyListeners();

    try {
      final added = await _service.toggle(product);
      _usingLiveData = true;
      if (added != !exists) {
        await refreshFromBackend();
      }
      return added;
    } catch (_) {
      _usingLiveData = false;
      if (exists) {
        _items.insert(0, product);
      } else {
        _items.removeWhere((item) => item.identity == product.identity);
      }
      await _persist();
      notifyListeners();
      return exists;
    }
  }

  Future<void> remove(HomeProduct product) async {
    _items.removeWhere((item) => item.identity == product.identity);
    await _persist();
    notifyListeners();

    try {
      final remote = await _service.remove(product);
      _items
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      await _persist();
      notifyListeners();
    } catch (_) {
      _usingLiveData = false;
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(_items.map((item) => item.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }
}
