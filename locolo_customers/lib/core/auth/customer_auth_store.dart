import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the customer JWT between app launches.
class CustomerAuthStore {
  CustomerAuthStore._();

  static const _tokenKey = 'lane_cart_access_token_v1';

  static final _storage = const FlutterSecureStorage();

  /// Called when a protected API returns 401.
  static VoidCallback? onUnauthorized;

  static Future<void> saveToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      await clearToken();
      return;
    }
    await _storage.write(key: _tokenKey, value: trimmed);
  }

  static Future<String?> getToken() => _storage.read(key: _tokenKey);

  static Future<void> clearToken() => _storage.delete(key: _tokenKey);

  static Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.trim().isNotEmpty;
  }

  static Future<void> notifyUnauthorized() async {
    await clearToken();
    onUnauthorized?.call();
  }
}
