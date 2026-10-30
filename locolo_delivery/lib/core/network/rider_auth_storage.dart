import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class RiderAuthStorage {
  static const _tokenKey = 'delivery_rider_token';
  static const _riderKey = 'delivery_rider_profile';
  static const _accessModeKey = 'delivery_access_mode';
  static const _phoneKey = 'delivery_session_phone';

  Future<void> saveSession({
    required String token,
    required Map<String, dynamic> rider,
    required String accessMode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_riderKey, jsonEncode(rider));
    await prefs.setString(_accessModeKey, accessMode);
    final phone = rider['phone']?.toString() ?? '';
    if (phone.isNotEmpty) {
      await prefs.setString(_phoneKey, phone);
    }
  }

  Future<void> updateAccess({
    required Map<String, dynamic> rider,
    required String accessMode,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_riderKey, jsonEncode(rider));
    await prefs.setString(_accessModeKey, accessMode);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) return null;
    return token;
  }

  Future<Map<String, dynamic>?> getRider() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_riderKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<String> getAccessMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessModeKey) ?? 'preview';
  }

  Future<String?> getPhone() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString(_phoneKey);
    if (phone == null || phone.length != 10) return null;
    return phone;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_riderKey);
    await prefs.remove(_accessModeKey);
    await prefs.remove(_phoneKey);
  }
}
