import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Customers Backend base URL.
///
/// **Local (debug):** probes LAN candidates (`192.168.*`, emulator, localhost).
/// **Live (release):** uses [liveApiBaseUrl] on VPS IP (override with dart-define).
///
/// Build override example:
/// ```
/// flutter build apk --dart-define=API_BASE_URL=http://72.61.253.19:9100
/// ```
class ApiConfig {
  /// Production Customers API (VPS IP, no domain). Override at build time with
  /// `--dart-define=API_BASE_URL=http://your-server-ip:9100`
  static const String liveApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://indigo-skunk-821870.hostingersite.com',
  );

  /// `local` | `production`. Empty = auto (debug→local, release→production).
  static const String _appEnv = String.fromEnvironment('APP_ENV');

  /// Local debug only. Keep false for store / production builds.
  static const bool forceLocalBackend = false;

  /// TEMP: skip login gate and auto-use a local test profile (local QA only).
  /// Set to `false` before Play Store / production release.
  static const bool bypassLogin = false;

  /// Dev profile used when [bypassLogin] is true.
  static const String bypassLoginName = 'Test User';
  static const String bypassLoginMobile = '9876543210';

  static const String _prefsKey = 'lane_cart_api_base_url_v1';

  /// Customers Backend (unified API port 9100) — LAN only, for local development.
  static const List<String> localCandidates = [
    'http://192.168.1.18:9100',
    'http://192.168.29.221:9100',
    'http://192.168.1.14:9100',
    'http://10.0.2.2:9100',
    'http://127.0.0.1:9100',
  ];

  static const Duration _probeTimeout = Duration(seconds: 3);

  static String? _activeBaseUrl;
  static Future<String>? _resolveInFlight;
  static bool _prefsLoaded = false;
  static DateTime? _lastHealthCheckAt;
  static const Duration _healthRecheckInterval = Duration(seconds: 45);

  /// True when the app should talk to the VPS API (release / production).
  static bool get isLiveMode {
    if (forceLocalBackend) return false;
    final env = _appEnv.trim().toLowerCase();
    if (env == 'local' || env == 'dev' || env == 'development') return false;
    if (env == 'production' || env == 'prod' || env == 'live') return true;
    return kReleaseMode;
  }

  static String get _normalizedLiveUrl {
    var url = liveApiBaseUrl.trim();
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    return url;
  }

  static String get baseUrl {
    if (_activeBaseUrl != null) return _activeBaseUrl!;
    if (isLiveMode) return _normalizedLiveUrl;
    return localCandidates.first;
  }

  /// Load last-known URL from disk (no network). Call early on splash.
  static Future<void> warmCache() async {
    if (isLiveMode) {
      _activeBaseUrl = _normalizedLiveUrl;
      return;
    }
    if (_activeBaseUrl != null) return;
    await _loadCachedUrl();
  }

  /// Returns a backend base URL.
  ///
  /// Live: fixed VPS URL (no LAN probe).
  /// Local: cached URL, or parallel probe of [localCandidates].
  static Future<String> resolve({bool force = false}) {
    if (isLiveMode) {
      final url = _normalizeLiveUrl(_normalizedLiveUrl);
      _activeBaseUrl = url;
      return Future.value(url);
    }
    return _resolveInFlight ??= _resolveLocal(force: force).whenComplete(() {
      _resolveInFlight = null;
    });
  }

  static String _normalizeLiveUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme.toLowerCase() != 'http' &&
            uri.scheme.toLowerCase() != 'https') ||
        uri.host.isEmpty) {
      throw StateError(
        'Live API URL must be http(s)://host:port. '
        'Set --dart-define=API_BASE_URL=http://your-server-ip:9100 '
        '(current: "$url").',
      );
    }
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static Future<void> _loadCachedUrl() async {
    if (_prefsLoaded) return;
    _prefsLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_prefsKey)?.trim();
      if (cached != null &&
          cached.isNotEmpty &&
          !cached.toLowerCase().startsWith('https://')) {
        // Only reuse LAN/http cache in local mode.
        _activeBaseUrl ??= cached;
      }
    } catch (_) {}
  }

  static Future<void> _persistUrl(String url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, url);
    } catch (_) {}
  }

  static Future<String> _resolveLocal({required bool force}) async {
    await _loadCachedUrl();

    final preferred = _activeBaseUrl;
    final shouldRecheckPreferred = force ||
        preferred == null ||
        _lastHealthCheckAt == null ||
        DateTime.now().difference(_lastHealthCheckAt!) >
            _healthRecheckInterval;

    if (!shouldRecheckPreferred) {
      return preferred;
    }

    if (!force && preferred != null && await _isReachable(preferred)) {
      _lastHealthCheckAt = DateTime.now();
      return preferred;
    }

    final urls = <String>[
      ...localCandidates,
      if (preferred != null && !localCandidates.contains(preferred)) preferred,
    ];

    final probes = await Future.wait(
      urls.map((url) async {
        final ok = await _isReachable(url);
        return ok ? url : null;
      }),
    );

    for (final url in probes) {
      if (url != null) {
        _activeBaseUrl = url;
        _lastHealthCheckAt = DateTime.now();
        // ignore: unawaited_futures
        _persistUrl(url);
        return url;
      }
    }

    _activeBaseUrl = null;
    _lastHealthCheckAt = null;
    await _clearPersistedUrl();
    throw StateError(
      'No backend reachable. Start unified Backend on port 9100 '
      '(PC IP should match ApiConfig.localCandidates). '
      'For release builds use VPS IP: --dart-define=API_BASE_URL=http://72.61.253.19:9100',
    );
  }

  static Future<void> _clearPersistedUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
  }

  static Future<bool> _isReachable(String baseUrl) async {
    final client = http.Client();
    try {
      final response = await client
          .get(Uri.parse('$baseUrl/health'))
          .timeout(_probeTimeout);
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

  /// Clears cache and finds a live host. Use after connection errors.
  static Future<String> recover() {
    if (isLiveMode) return resolve(force: true);
    _activeBaseUrl = null;
    _lastHealthCheckAt = null;
    return resolve(force: true);
  }

  /// Turns relative `/uploads/...` paths into absolute media URLs.
  /// Also rewrites localhost absolute URLs (saved by vendor upload on PC)
  /// so phones can load images from the reachable API host.
  static String? resolveMediaUrl(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final trimmed = url.trim();

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null) return trimmed;
      final host = uri.host.toLowerCase();
      final isLoopback = host == 'localhost' ||
          host == '127.0.0.1' ||
          host == '0.0.0.0' ||
          host == '::1';
      if (!isLoopback) return trimmed;
      final path = uri.path.isEmpty ? '/' : uri.path;
      return '$baseUrl$path${uri.hasQuery ? '?${uri.query}' : ''}';
    }

    if (trimmed.startsWith('/')) {
      return '$baseUrl$trimmed';
    }
    return '$baseUrl/$trimmed';
  }
}
