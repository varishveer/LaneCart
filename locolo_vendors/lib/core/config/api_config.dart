import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiConfig {
  /// Optional override:
  /// `flutter run --dart-define=API_BASE_URL=http://192.168.1.18:9100`
  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// Live Lane Cart API (VPS) — release builds only.
  static const String liveBaseUrl = 'https://indigo-skunk-821870.hostingersite.com';

  /// Current PC LAN IP for phone testing (update if Wi‑Fi IP changes).
  static const String _lanHost = '192.168.1.18';

  static String? _activeBaseUrl;
  static Future<String>? _resolveInFlight;

  /// Debug/local: only local backends. Never hits live while testing.
  static List<String> get _localCandidates {
    return [
      // Physical phone on same Wi‑Fi
      'http://$_lanHost:9100',
      // Android emulator → host machine
      'http://10.0.2.2:9100',
      // Windows / iOS simulator / desktop
      'http://127.0.0.1:9100',
      'http://localhost:9100',
    ];
  }

  static List<String> get candidates {
    if (_override.isNotEmpty) return [_override];
    if (kReleaseMode) return const [liveBaseUrl];
    return _localCandidates;
  }

  static String get baseUrl {
    if (_activeBaseUrl != null) return _activeBaseUrl!;
    if (_override.isNotEmpty) return _override;
    if (candidates.isNotEmpty) return candidates.first;
    return liveBaseUrl;
  }

  static List<String> get _probeList {
    final urls = <String>[...candidates];
    if (_activeBaseUrl != null) {
      urls.remove(_activeBaseUrl);
      urls.insert(0, _activeBaseUrl!);
    }
    return urls;
  }

  static Future<String> resolve({bool force = false}) {
    if (!force && _activeBaseUrl != null && _override.isEmpty) {
      return Future.value(_activeBaseUrl!);
    }
    return _resolveInFlight ??= _resolveInternal(force: force).whenComplete(() {
      _resolveInFlight = null;
    });
  }

  static Future<String> _resolveInternal({required bool force}) async {
    if (_override.isNotEmpty) {
      _activeBaseUrl = _override;
      if (!await _isReachable(_activeBaseUrl!)) {
        throw StateError(
          'Backend not reachable at API_BASE_URL=$_override',
        );
      }
      return _activeBaseUrl!;
    }

    if (!force && _activeBaseUrl != null) {
      if (await _isReachable(_activeBaseUrl!)) {
        return _activeBaseUrl!;
      }
      _activeBaseUrl = null;
    }

    for (final url in _probeList) {
      if (await _isReachable(url)) {
        _activeBaseUrl = url;
        if (kDebugMode) {
          // ignore: avoid_print
          print('[ApiConfig] Using $url');
        }
        return url;
      }
    }

    _activeBaseUrl = null;
    throw StateError(
      kReleaseMode
          ? 'Backend not reachable at $liveBaseUrl.'
          : 'Local backend not reachable. Start Backend on port 9100. '
              'Phone must be on same Wi‑Fi. PC IP: $_lanHost',
    );
  }

  static Future<bool> _isReachable(String baseUrl) async {
    final client = http.Client();
    try {
      final response = await client
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 3));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      final body = jsonDecode(response.body);
      return body is Map && body['success'] == true;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  static void reset() {
    _activeBaseUrl = null;
  }

  /// True when running on Android emulator (approximate).
  static bool get isAndroidEmulatorHint =>
      !kIsWeb && Platform.isAndroid;
}
