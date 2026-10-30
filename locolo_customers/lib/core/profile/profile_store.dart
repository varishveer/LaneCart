import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../cart/cart_store.dart';
import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';
import '../utils/phone_validation.dart';

/// Customer profile + password auth (Customers Backend).
class ProfileStore extends ChangeNotifier {
  ProfileStore._();

  static final ProfileStore instance = ProfileStore._();

  static AppStrings get _s => AppStrings(LocaleController.instance.language);

  static const _storageKey = 'lane_cart_profile_v1';

  String _name = '';
  String _mobile = '';
  String _email = '';
  int _passwordRevision = 0;
  bool _ready = false;
  bool _usingLiveData = false;

  bool get isReady => _ready;
  bool get usingLiveData => _usingLiveData;
  String get name => _name;
  String get mobile => _mobile;
  String get email => _email;
  int get passwordRevision => _passwordRevision;
  bool get isSignedIn =>
      _name.trim().length >= 2 && PhoneValidation.isValidIndianMobile(_mobile);

  /// True when [ApiConfig.bypassLogin] applied a local test session (no password).
  bool get isLoginBypassActive =>
      ApiConfig.bypassLogin && isSignedIn && _passwordRevision <= 0;

  String get displayName => isSignedIn ? _name.trim() : _s.guest;

  /// Offline keeps local login; only a confirmed-invalid session signs out.
  bool _sessionVerified = false;
  bool get sessionVerified => _sessionVerified;

  Future<void> init() async {
    if (_ready) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          _name = decoded['name']?.toString() ?? '';
          _mobile = decoded['mobile']?.toString() ?? '';
          _email = decoded['email']?.toString() ?? '';
          _passwordRevision =
              (decoded['passwordRevision'] as num?)?.toInt() ?? 0;
        }
      } catch (_) {
        _name = '';
        _mobile = '';
        _email = '';
        _passwordRevision = 0;
      }
    }
    _ready = true;
    if (ApiConfig.bypassLogin && !isSignedIn) {
      await _applyDevBypass();
    }
    notifyListeners();
    // ignore: unawaited_futures
    refreshFromBackend();
  }

  Future<Map<String, String>> _headers() async {
    final deviceId = await DeviceIdStore.get();
    return {
      'Content-Type': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  Future<void> refreshFromBackend() async {
    if (ApiConfig.bypassLogin && isLoginBypassActive) {
      _usingLiveData = false;
      notifyListeners();
      return;
    }
    try {
      await ApiConfig.resolve();
      if (isSignedIn && _passwordRevision > 0) {
        final status = await _checkSessionStatus();
        if (status == _SessionStatus.invalid) {
          // Password changed / account removed — must re-login.
          await signOut(clearRemote: false);
          return;
        }
        if (status == _SessionStatus.valid) {
          _sessionVerified = true;
        }
        // unknown (offline / server blip) → keep local login.
      }

      final deviceId = await DeviceIdStore.get();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/profile')
          .replace(queryParameters: {'deviceId': deviceId});
      final response = await http
          .get(uri, headers: await _headers())
          .timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(_s.failedToLoadProfile);
      }
      final profile = decoded['data']?['profile'];
      if (profile is Map) {
        final remoteName = profile['customerName']?.toString() ?? '';
        final remoteMobile = profile['customerMobile']?.toString() ?? '';
        if (remoteName.length >= 2 &&
            PhoneValidation.isValidIndianMobile(remoteMobile)) {
          // Only adopt remote identity if it matches this signed-in account,
          // or user is not signed in via password session.
          final remoteNorm =
              PhoneValidation.normalizeIndianMobile(remoteMobile);
          if (!isSignedIn ||
              _passwordRevision <= 0 ||
              remoteNorm == _mobile) {
            _name = remoteName;
            _mobile = remoteNorm;
            _usingLiveData = true;
            await _persist();
            notifyListeners();
          }
        } else if (isSignedIn &&
            _passwordRevision > 0 &&
            _sessionVerified) {
          // Server cleared this device after password reset while we were online.
          await signOut(clearRemote: false);
        }
      }
    } catch (_) {
      // Network / API down — keep local login (user asked to stay signed in).
      _usingLiveData = false;
      notifyListeners();
    }
  }

  /// Confirmed invalid → logout. Offline/unknown → stay signed in.
  Future<_SessionStatus> _checkSessionStatus() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/auth/session')
          .replace(queryParameters: {
        'mobile': _mobile,
        'passwordRevision': '$_passwordRevision',
      });
      final response = await http
          .get(uri, headers: await _headers())
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 401 || response.statusCode == 403) {
        return _SessionStatus.invalid;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return _SessionStatus.unknown;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['success'] != true) {
        return _SessionStatus.unknown;
      }
      final data = decoded['data'];
      if (data is! Map) return _SessionStatus.unknown;

      if (data['valid'] == true) return _SessionStatus.valid;
      if (data['valid'] == false) return _SessionStatus.invalid;
      return _SessionStatus.unknown;
    } catch (_) {
      // No internet / timeout — do not force logout.
      return _SessionStatus.unknown;
    }
  }

  /// Re-check session when about to do a sensitive action (optional helper).
  /// Returns false only when the server confirmed the session is invalid.
  Future<bool> ensureSessionStillAllowed() async {
    if (ApiConfig.bypassLogin && isLoginBypassActive) return true;
    if (!isSignedIn || _passwordRevision <= 0) return true;
    try {
      await ApiConfig.resolve();
    } catch (_) {
      return true; // offline — allow local session
    }
    final status = await _checkSessionStatus();
    if (status == _SessionStatus.invalid) {
      await signOut(clearRemote: false);
      return false;
    }
    if (status == _SessionStatus.valid) {
      _sessionVerified = true;
    }
    return true;
  }

  /// Returns true if an account already exists for this mobile.
  Future<bool> checkMobileExists(String mobile) async {
    final normalized = PhoneValidation.normalizeIndianMobile(mobile);
    if (!PhoneValidation.isValidIndianMobile(normalized)) {
      throw Exception(
        PhoneValidation.validationError(mobile) ??
            _s.enterValid10DigitMobile,
      );
    }
    await ApiConfig.resolve();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/auth/check-mobile');
    final response = await http
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({'mobile': normalized}),
        )
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Could not verify mobile'
            : 'Could not verify mobile',
      );
    }
    return decoded['data']?['exists'] == true;
  }

  Future<void> register({
    required String mobile,
    String email = '',
    required String password,
    String? name,
  }) async {
    final normalized = PhoneValidation.normalizeIndianMobile(mobile);
    if (!PhoneValidation.isValidIndianMobile(normalized)) {
      throw Exception(
        PhoneValidation.validationError(mobile) ??
            _s.enterValid10DigitMobile,
      );
    }
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedEmail.isNotEmpty && !_isValidEmail(trimmedEmail)) {
      throw Exception(_s.enterValidEmailAddress);
    }
    if (password.length < 6) {
      throw Exception(_s.passwordTooShort);
    }

    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/auth/register');
    final response = await http
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'mobile': normalized,
            'email': trimmedEmail,
            'password': password,
            if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
          }),
        )
        .timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Could not create account'
            : 'Could not create account',
      );
    }
    // Account created — caller sends user to login (not auto signed-in).
    _usingLiveData = true;
    notifyListeners();
  }

  Future<void> login({
    required String mobile,
    required String password,
  }) async {
    final normalized = PhoneValidation.normalizeIndianMobile(mobile);
    if (!PhoneValidation.isValidIndianMobile(normalized)) {
      throw Exception(
        PhoneValidation.validationError(mobile) ??
            _s.enterValid10DigitMobile,
      );
    }
    if (password.isEmpty) {
      throw Exception(_s.enterYourPassword);
    }

    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/auth/login');
    final response = await http
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'mobile': normalized,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Could not sign in'
            : 'Could not sign in',
      );
    }
    final account = decoded['data']?['account'];
    if (account is! Map) {
      throw Exception(_s.couldNotSignIn);
    }
    final nextMobile =
        PhoneValidation.normalizeIndianMobile(account['mobile']?.toString() ?? '');
    final switchingAccount =
        isSignedIn && _mobile.isNotEmpty && _mobile != nextMobile;
    if (switchingAccount || !CartStore.instance.isEmpty) {
      await CartStore.instance.resetForSessionChange();
    }
    await _applyAccount(Map<String, dynamic>.from(account));
  }

  Future<void> save({
    required String name,
    required String mobile,
    String? email,
  }) async {
    final normalized = PhoneValidation.normalizeIndianMobile(mobile);
    if (!PhoneValidation.isValidIndianMobile(normalized)) {
      throw Exception(
        PhoneValidation.validationError(mobile) ??
            _s.enterValid10DigitMobile,
      );
    }
    final trimmedEmail = (email ?? _email).trim().toLowerCase();
    if (trimmedEmail.isNotEmpty && !_isValidEmail(trimmedEmail)) {
      throw Exception(_s.enterValidEmailAddress);
    }
    _name = name.trim();
    _mobile = normalized;
    _email = trimmedEmail;
    await _persist();
    notifyListeners();

    try {
      await ApiConfig.resolve();
      final deviceId = await DeviceIdStore.get();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/profile');
      final response = await http
          .put(
            uri,
            headers: await _headers(),
            body: jsonEncode({
              'deviceId': deviceId,
              'customerName': _name,
              'customerMobile': _mobile,
            }),
          )
          .timeout(const Duration(seconds: 10));
      _usingLiveData =
          response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      _usingLiveData = false;
    }
    notifyListeners();
  }

  Future<void> requestPasswordReset(String mobile) async {
    final normalized = PhoneValidation.normalizeIndianMobile(mobile);
    if (!PhoneValidation.isValidIndianMobile(normalized)) {
      throw Exception(
        PhoneValidation.validationError(mobile) ??
            _s.enterValid10DigitMobile,
      );
    }
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri =
        Uri.parse('${ApiConfig.baseUrl}/api/customers/auth/forgot-password');
    final response = await http
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'mobile': normalized,
          }),
        )
        .timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Could not request reset'
            : 'Could not request reset',
      );
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (!PhoneValidation.isValidIndianMobile(_mobile)) {
      throw Exception(_s.signInAgainToChangePassword);
    }
    if (oldPassword.isEmpty) {
      throw Exception(_s.enterCurrentPasswordValidation);
    }
    if (newPassword.length < 6) {
      throw Exception(_s.newPasswordMinLength6);
    }
    if (oldPassword == newPassword) {
      throw Exception(_s.newPasswordDifferentFromOld);
    }

    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri =
        Uri.parse('${ApiConfig.baseUrl}/api/customers/auth/change-password');
    final response = await http
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'mobile': _mobile,
            'oldPassword': oldPassword,
            'newPassword': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 12));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Could not change password'
            : 'Could not change password',
      );
    }
    final account = decoded['data']?['account'];
    if (account is Map) {
      await _applyAccount(Map<String, dynamic>.from(account));
    }
  }

  Future<void> signOut({bool clearRemote = false}) async {
    await CartStore.instance.resetForSessionChange();

    _name = '';
    _mobile = '';
    _email = '';
    _passwordRevision = 0;
    _sessionVerified = false;
    await _persist();
    notifyListeners();

    if (!clearRemote) return;

    try {
      await ApiConfig.resolve();
      final deviceId = await DeviceIdStore.get();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/profile')
          .replace(queryParameters: {'deviceId': deviceId});
      await http
          .delete(uri, headers: await _headers())
          .timeout(const Duration(seconds: 8));
      _usingLiveData = true;
    } catch (_) {
      _usingLiveData = false;
    }
    notifyListeners();
  }

  Future<void> _applyDevBypass() async {
    _name = ApiConfig.bypassLoginName.trim();
    _mobile = PhoneValidation.normalizeIndianMobile(ApiConfig.bypassLoginMobile);
    _email = '';
    _passwordRevision = 0;
    _sessionVerified = false;
    _usingLiveData = false;
    await _persist();
  }

  Future<void> _applyAccount(Map<String, dynamic> account) async {
    final remoteName = account['name']?.toString().trim() ?? '';
    final remoteMobile = account['mobile']?.toString() ?? '';
    final remoteEmail = account['email']?.toString() ?? '';
    _name = remoteName.length >= 2
        ? remoteName
        : (remoteEmail.contains('@')
            ? remoteEmail.split('@').first
            : 'Customer');
    _mobile = PhoneValidation.normalizeIndianMobile(remoteMobile);
    _email = remoteEmail.trim().toLowerCase();
    _passwordRevision = (account['passwordRevision'] as num?)?.toInt() ?? 1;
    _usingLiveData = true;
    _sessionVerified = true;
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'name': _name,
        'mobile': _mobile,
        'email': _email,
        'passwordRevision': _passwordRevision,
      }),
    );
  }

  static bool _isValidEmail(String value) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
  }
}

enum _SessionStatus { valid, invalid, unknown }
