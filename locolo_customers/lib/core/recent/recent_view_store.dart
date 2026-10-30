import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mock/home_mock_data.dart';
import 'recent_view_service.dart';

/// Recently viewed products synced with Customers Backend.
class RecentViewStore extends ChangeNotifier {
  RecentViewStore._();

  static final RecentViewStore instance = RecentViewStore._();

  static const _storageKey = 'lane_cart_recent_views_v1';
  static const _maxItems = 12;

  final RecentViewService _service = RecentViewService();
  final List<HomeProduct> _items = [];
  bool _ready = false;
  bool _usingLiveData = false;

  bool get isReady => _ready;
  bool get usingLiveData => _usingLiveData;
  List<HomeProduct> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.length;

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
      final remote = await _service.fetchRecentViews();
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

  Future<void> add(HomeProduct product) async {
    _items.removeWhere((item) => item.identity == product.identity);
    _items.insert(0, product);
    if (_items.length > _maxItems) {
      _items.removeRange(_maxItems, _items.length);
    }
    await _persist();
    notifyListeners();

    try {
      final remote = await _service.add(product);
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

  Future<void> clear() async {
    _items.clear();
    await _persist();
    notifyListeners();

    try {
      final remote = await _service.clear();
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
