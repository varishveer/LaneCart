import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthStorage {
  static const _legacyTokenKey = 'vendor_token';
  static const _secureTokenKey = 'vendor_token_secure';
  static const _vendorKey = 'vendor_profile';
  static const _rememberEnabledKey = 'vendor_remember_enabled';
  static const _rememberIdentifierKey = 'vendor_remember_identifier';
  static const _legacyRememberPasswordKey = 'vendor_remember_password';
  static const _secureRememberPasswordKey = 'vendor_remember_password_secure';

  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveSession({
    required String token,
    required Map<String, dynamic> vendor,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_vendorKey, jsonEncode(vendor));
    await prefs.remove(_legacyTokenKey);
    await _secure.write(key: _secureTokenKey, value: token);
  }

  Future<void> saveRememberedLogin({
    required String identifier,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberEnabledKey, true);
    await prefs.setString(_rememberIdentifierKey, identifier.trim());
    await prefs.remove(_legacyRememberPasswordKey);
    await _secure.write(
      key: _secureRememberPasswordKey,
      value: password,
    );
  }

  Future<void> updateRememberedPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_rememberEnabledKey) ?? false;
    if (!enabled) return;
    await prefs.remove(_legacyRememberPasswordKey);
    await _secure.write(
      key: _secureRememberPasswordKey,
      value: password,
    );
  }

  Future<void> clearRememberedLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberEnabledKey, false);
    await prefs.remove(_rememberIdentifierKey);
    await prefs.remove(_legacyRememberPasswordKey);
    await _secure.delete(key: _secureRememberPasswordKey);
  }

  Future<({bool enabled, String identifier, String password})>
      getRememberedLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_rememberEnabledKey) ?? false;
    if (!enabled) {
      return (enabled: false, identifier: '', password: '');
    }

    final identifier = prefs.getString(_rememberIdentifierKey) ?? '';
    var password = await _secure.read(key: _secureRememberPasswordKey) ?? '';

    final legacy = prefs.getString(_legacyRememberPasswordKey);
    if (password.isEmpty && legacy != null && legacy.isNotEmpty) {
      password = legacy;
      await _secure.write(key: _secureRememberPasswordKey, value: legacy);
    }
    if (prefs.containsKey(_legacyRememberPasswordKey)) {
      await prefs.remove(_legacyRememberPasswordKey);
    }

    return (
      enabled: true,
      identifier: identifier,
      password: password,
    );
  }

  Future<String?> getToken() async {
    var token = await _secure.read(key: _secureTokenKey);
    if (token != null && token.isNotEmpty) return token;

    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(_legacyTokenKey);
    if (legacy != null && legacy.isNotEmpty) {
      await _secure.write(key: _secureTokenKey, value: legacy);
      await prefs.remove(_legacyTokenKey);
      return legacy;
    }
    return null;
  }

  Future<Map<String, dynamic>?> getVendor() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_vendorKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyTokenKey);
    await prefs.remove(_vendorKey);
    await _secure.delete(key: _secureTokenKey);
  }
}
