import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Stable guest device id for cart / orders (no OTP auth yet).
class DeviceIdStore {
  DeviceIdStore._();

  static const _storageKey = 'lane_cart_device_id_v1';
  static String? _cached;

  static Future<String> get() async {
    if (_cached != null && _cached!.isNotEmpty) return _cached!;

    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_storageKey);
    if (id == null || id.length < 8) {
      final rand = Random.secure();
      final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
      id = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      await prefs.setString(_storageKey, id);
    }
    _cached = id;
    return id;
  }
}
