import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';
import 'address_service.dart';

/// Place type shown to admin / delivery rider — only these three.
abstract final class AddressPlaceTypes {
  static const home = 'Home';
  static const work = 'Work';
  static const other = 'Other';
  static const all = [home, work, other];

  static String normalize(String? raw) {
    final value = (raw ?? '').trim();
    for (final option in all) {
      if (option.toLowerCase() == value.toLowerCase()) return option;
    }
    // Legacy free-text labels → Other (user nickname may hold the old text).
    if (value.isEmpty) return home;
    return other;
  }
}

class CustomerAddress {
  const CustomerAddress({
    required this.id,
    required this.label,
    this.savedAs = '',
    required this.line1,
    this.line2 = '',
    this.landmark = '',
    required this.city,
    required this.pincode,
    this.isDefault = false,
  });

  final String id;

  /// Home / Work / Other — admin + rider.
  final String label;

  /// Optional nickname — customer app only ("Save address as").
  final String savedAs;

  final String line1;
  final String line2;
  final String landmark;
  final String city;
  final String pincode;
  final bool isDefault;

  /// What the shopper sees in the app.
  String get displayTitle {
    final custom = savedAs.trim();
    if (custom.isNotEmpty) return custom;
    return AddressPlaceTypes.normalize(label);
  }

  String get singleLine {
    final parts = <String>[
      line1.trim(),
      if (line2.trim().isNotEmpty) line2.trim(),
      if (landmark.trim().isNotEmpty) landmark.trim(),
      city.trim(),
      pincode.trim(),
    ];
    return parts.where((p) => p.isNotEmpty).join(', ');
  }

  /// Payload for orders / admin / rider (place type + lines).
  String get deliveryLineForOps {
    final type = AddressPlaceTypes.normalize(label);
    final body = singleLine;
    if (body.isEmpty) return type;
    return '$type · $body';
  }

  CustomerAddress copyWith({
    String? id,
    String? label,
    String? savedAs,
    String? line1,
    String? line2,
    String? landmark,
    String? city,
    String? pincode,
    bool? isDefault,
  }) {
    return CustomerAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      savedAs: savedAs ?? this.savedAs,
      line1: line1 ?? this.line1,
      line2: line2 ?? this.line2,
      landmark: landmark ?? this.landmark,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': AddressPlaceTypes.normalize(label),
        'savedAs': savedAs.trim(),
        'line1': line1,
        'line2': line2,
        'landmark': landmark,
        'city': city,
        'pincode': pincode,
        'isDefault': isDefault,
      };

  factory CustomerAddress.fromJson(Map<String, dynamic> json) {
    final rawLabel = json['label']?.toString() ?? 'Home';
    final placeType = AddressPlaceTypes.normalize(rawLabel);
    final savedAs = json['savedAs']?.toString() ?? '';
    // Migrate old free-text labels into savedAs when they weren't Home/Work/Other.
    final migratedSavedAs = savedAs.trim().isNotEmpty
        ? savedAs.trim()
        : (placeType == AddressPlaceTypes.other &&
                rawLabel.trim().isNotEmpty &&
                AddressPlaceTypes.all
                    .every((o) => o.toLowerCase() != rawLabel.trim().toLowerCase())
            ? rawLabel.trim()
            : '');

    return CustomerAddress(
      id: json['id']?.toString() ?? '',
      label: placeType,
      savedAs: migratedSavedAs,
      line1: json['line1']?.toString() ?? '',
      line2: json['line2']?.toString() ?? '',
      landmark: json['landmark']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      pincode: json['pincode']?.toString() ?? '',
      isDefault: json['isDefault'] == true,
    );
  }
}

/// Delivery addresses synced with Customers Backend (device-scoped).
class AddressStore extends ChangeNotifier {
  AddressStore._();

  static final AddressStore instance = AddressStore._();

  static const _storageKey = 'lane_cart_addresses_v2';

  final AddressService _service = AddressService();
  final List<CustomerAddress> _items = [];
  bool _ready = false;
  bool _usingLiveData = false;

  bool get isReady => _ready;
  bool get usingLiveData => _usingLiveData;
  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;
  List<CustomerAddress> get items => List.unmodifiable(_items);

  CustomerAddress? get defaultAddress {
    for (final item in _items) {
      if (item.isDefault) return item;
    }
    return _items.isEmpty ? null : _items.first;
  }

  Future<void> init() async {
    if (_ready) return;
    final prefs = await SharedPreferences.getInstance();
    var raw = prefs.getString(_storageKey);
    raw ??= prefs.getString('lane_cart_addresses_v1');
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _items
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map((row) =>
                      CustomerAddress.fromJson(Map<String, dynamic>.from(row)))
                  .where((row) => row.id.isNotEmpty && row.line1.isNotEmpty),
            );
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
      final remote = await _service.fetchAddresses();
      _items
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      await _persist();
      notifyListeners();
    } catch (_) {
      _usingLiveData = false;
      if (_items.isNotEmpty) {
        try {
          final remote = await _service.syncAddresses(_items);
          _items
            ..clear()
            ..addAll(remote);
          _usingLiveData = true;
          await _persist();
          notifyListeners();
        } catch (_) {}
      }
    }
  }

  Future<void> upsert(CustomerAddress address) async {
    final cleaned = address.copyWith(
      label: AddressPlaceTypes.normalize(address.label),
      savedAs: address.savedAs.trim(),
      line1: address.line1.trim(),
      line2: address.line2.trim(),
      landmark: address.landmark.trim(),
      city: address.city.trim().isEmpty ? 'Lucknow' : address.city.trim(),
      pincode: address.pincode.trim(),
    );
    if (cleaned.line1.isEmpty) {
      throw Exception(
        AppStrings(LocaleController.instance.language).enterHouseStreetAddress,
      );
    }
    if (cleaned.pincode.length != 6 ||
        int.tryParse(cleaned.pincode) == null) {
      throw Exception(
        AppStrings(LocaleController.instance.language).enterValidPincode6,
      );
    }

    final index = _items.indexWhere((row) => row.id == cleaned.id);
    var next = List<CustomerAddress>.from(_items);
    if (cleaned.isDefault || next.isEmpty) {
      next = next
          .map((row) => row.copyWith(isDefault: false))
          .toList(growable: true);
    }
    final toSave = cleaned.copyWith(
      isDefault: cleaned.isDefault || next.isEmpty,
    );
    if (index >= 0) {
      next[index] = toSave;
    } else {
      next.insert(0, toSave);
    }
    if (!next.any((row) => row.isDefault) && next.isNotEmpty) {
      next[0] = next[0].copyWith(isDefault: true);
    }
    _items
      ..clear()
      ..addAll(next);
    await _persist();
    notifyListeners();

    try {
      final remote = await _service.upsert(toSave);
      _items
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      await _persist();
      notifyListeners();
    } catch (error) {
      _usingLiveData = false;
      // Roll back optimistic local write — production requires backend save.
      await refreshFromBackend();
      throw Exception(
        error.toString().replaceFirst('Exception: ', '').trim().isEmpty
            ? 'Could not save address. Check your connection and try again.'
            : error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> setDefault(String id) async {
    final previous = List<CustomerAddress>.from(_items);
    final next = _items
        .map((row) => row.copyWith(isDefault: row.id == id))
        .toList(growable: false);
    _items
      ..clear()
      ..addAll(next);
    await _persist();
    notifyListeners();

    try {
      final remote = await _service.setDefault(id);
      _items
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      await _persist();
      notifyListeners();
    } catch (error) {
      _usingLiveData = false;
      _items
        ..clear()
        ..addAll(previous);
      await _persist();
      notifyListeners();
      throw Exception(
        error.toString().replaceFirst('Exception: ', '').trim().isEmpty
            ? 'Could not update default address.'
            : error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> remove(String id) async {
    final previous = List<CustomerAddress>.from(_items);
    _items.removeWhere((row) => row.id == id);
    if (_items.isNotEmpty && !_items.any((row) => row.isDefault)) {
      _items[0] = _items[0].copyWith(isDefault: true);
    }
    await _persist();
    notifyListeners();

    try {
      final remote = await _service.remove(id);
      _items
        ..clear()
        ..addAll(remote);
      _usingLiveData = true;
      await _persist();
      notifyListeners();
    } catch (error) {
      _usingLiveData = false;
      _items
        ..clear()
        ..addAll(previous);
      await _persist();
      notifyListeners();
      throw Exception(
        error.toString().replaceFirst('Exception: ', '').trim().isEmpty
            ? 'Could not remove address.'
            : error.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_items.map((row) => row.toJson()).toList()),
    );
  }
}
