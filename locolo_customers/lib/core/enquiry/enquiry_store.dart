import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mock/enquiry_mock_data.dart';
import 'enquiry_service.dart';

/// Enquiry store synced with Customers Backend.
class EnquiryStore extends ChangeNotifier {
  EnquiryStore._();

  static final EnquiryStore instance = EnquiryStore._();

  static const _storageKey = 'lane_cart_enquiries_v1';
  static const pollInterval = Duration(seconds: 20);
  static const focusedPollInterval = Duration(seconds: 12);

  final EnquiryService _service = EnquiryService();
  final List<EnquiryItem> _items = [];
  bool _ready = false;
  bool _loading = false;
  bool _usingLiveData = false;
  String? _lastError;
  int _watchers = 0;
  String? _focusedEnquiryId;
  Timer? _pollTimer;

  bool get isReady => _ready;
  bool get isLoading => _loading;
  bool get usingLiveData => _usingLiveData;
  bool get isWatching => _watchers > 0;
  String? get lastError => _lastError;
  List<EnquiryItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;

  bool get hasSearching =>
      _items.any((item) => item.status == EnquiryStatus.searching);

  bool get needsPolling =>
      _watchers > 0 &&
      (_focusedEnquiryId != null || hasSearching || _items.isNotEmpty);

  Future<void> init() async {
    if (_ready) return;
    await _loadLocal();
    _ready = true;
    notifyListeners();
    // ignore: unawaited_futures
    refreshFromBackend(silent: true);
  }

  /// Keep enquiries fresh while Enquiry UI is visible.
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

  /// Faster polling for a single enquiry details screen.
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
    if (_focusedEnquiryId != null) {
      return refreshOne(_focusedEnquiryId!);
    }
    return refreshFromBackend(silent: silent);
  }

  /// Call on app resume / enquiry tab select.
  Future<void> refreshIfNeeded({bool force = false}) {
    if (!_ready) return init();
    if (force || hasSearching || _items.isNotEmpty) {
      return refreshFromBackend(silent: true);
    }
    return Future.value();
  }

  void _restartPollTimer() {
    _pollTimer?.cancel();
    final interval =
        _focusedEnquiryId != null ? focusedPollInterval : pollInterval;
    _pollTimer = Timer.periodic(interval, (_) {
      if (_watchers <= 0) return;
      if (_focusedEnquiryId != null) {
        // ignore: unawaited_futures
        refreshOne(_focusedEnquiryId!);
        return;
      }
      if (!hasSearching && _items.isEmpty) return;
      // ignore: unawaited_futures
      refreshFromBackend(silent: true);
    });
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _items.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final row in decoded.whereType<Map>()) {
            _items.add(EnquiryItem.fromJson(Map<String, dynamic>.from(row)));
          }
        }
      } catch (_) {
        _items.clear();
      }
    }
  }

  Future<void> refreshFromBackend({bool silent = false}) async {
    if (!silent) {
      _loading = true;
      notifyListeners();
    }
    try {
      final remote = await _service.fetchEnquiries();
      _items
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      _lastError = null;
      await _persist();
    } catch (error) {
      _usingLiveData = false;
      _lastError = error.toString().replaceFirst('Exception: ', '');
    } finally {
      if (!silent) _loading = false;
      notifyListeners();
    }
  }

  Future<EnquiryItem> submit({
    required String productName,
    required String description,
    required String market,
    required String photoUrl,
  }) async {
    final item = await _service.submitEnquiry(
      productName: productName,
      description: description,
      market: market,
      photoUrl: photoUrl,
    );
    _items.removeWhere((row) => row.id == item.id);
    _items.insert(0, item);
    _usingLiveData = true;
    _lastError = null;
    await _persist();
    notifyListeners();
    _restartPollTimer();
    return item;
  }

  Future<String> uploadPhoto(String localPath) {
    return _service.uploadPhoto(localPath);
  }

  Future<EnquiryItem?> refreshOne(String id) async {
    try {
      final item = await _service.fetchEnquiry(id);
      final index = _items.indexWhere((row) => row.id == item.id);
      if (index >= 0) {
        _items[index] = item;
      } else {
        _items.insert(0, item);
      }
      _usingLiveData = true;
      _lastError = null;
      await _persist();
      notifyListeners();
      return item;
    } catch (error) {
      _lastError = error.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return byId(id);
    }
  }

  Future<EnquiryItem> add(EnquiryItem item) async {
    _items.insert(0, item);
    await _persist();
    notifyListeners();
    return item;
  }

  Future<void> upsert(EnquiryItem item) async {
    final index = _items.indexWhere((row) => row.id == item.id);
    if (index >= 0) {
      _items[index] = item;
    } else {
      _items.insert(0, item);
    }
    await _persist();
    notifyListeners();
  }

  EnquiryItem? byId(String id) {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(_items.map((item) => item.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }
}
