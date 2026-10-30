import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';

class AuthService {
  AuthService({
    ApiClient? apiClient,
    AuthStorage? authStorage,
  })  : _api = apiClient ?? ApiClient(),
        _storage = authStorage ?? AuthStorage();

  final ApiClient _api;
  final AuthStorage _storage;

  Future<List<String>> fetchCategories() async {
    try {
      final result = await _api.getJson('/api/categories');
      final data = result['data'] as Map<String, dynamic>?;

      final categoryNames = (data?['categoryNames'] as List<dynamic>? ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (categoryNames.isNotEmpty) return categoryNames;

      final categoriesList = data?['categories'] as List<dynamic>? ?? [];
      final namesFromCategories = categoriesList
          .map((item) {
            if (item is Map<String, dynamic>) {
              return item['name']?.toString().trim() ?? '';
            }
            return item.toString().trim();
          })
          .where((name) => name.isNotEmpty)
          .toList();
      if (namesFromCategories.isNotEmpty) return namesFromCategories;
    } catch (_) {}
    return const [
      'Chikan & Embroidery',
      'Artificial Jewelry & Accessories',
      'Decorative Items',
      'Toys & Gift Shop',
      "Women's Clothing",
    ];
  }

  Future<List<String>> fetchMarkets() async {
    try {
      final result = await _api.getJson('/api/markets');
      final data = result['data'] as Map<String, dynamic>?;

      final marketNames = (data?['marketNames'] as List<dynamic>? ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (marketNames.isNotEmpty) return marketNames;

      final marketsList = data?['markets'] as List<dynamic>? ?? [];
      final namesFromMarkets = marketsList
          .map((item) {
            if (item is Map<String, dynamic>) {
              return item['name']?.toString().trim() ?? '';
            }
            return item.toString().trim();
          })
          .where((name) => name.isNotEmpty)
          .toList();
      if (namesFromMarkets.isNotEmpty) return namesFromMarkets;
    } catch (_) {}
    return const [
      'Aminabad',
      'Hazratganj',
      'Chowk',
      'Alambagh',
      'Gomti Nagar',
      'Charbagh',
      'Indira Nagar',
      'Mahanagar',
      'Aliganj',
    ];
  }

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    final result = await _api.postJson(
      '/api/auth/login',
      body: {
        'identifier': identifier.trim(),
        'password': password,
      },
    );

    final data = result['data'] as Map<String, dynamic>? ?? {};
    final token = data['token']?.toString();
    final vendor = data['vendor'] as Map<String, dynamic>?;

    if (token == null || vendor == null) {
      throw ApiException('Invalid login response from server');
    }

    await _storage.saveSession(token: token, vendor: vendor);
    return vendor;
  }

  static String _normalizeCategoryForLegacyServer(String category) {
    final trimmed = category.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return 'General';
  }

  Future<Map<String, dynamic>> registerShop({
    required String shopName,
    required String ownerName,
    required String mobile,
    required String category,
    required String market,
    required String paymentUtrId,
    required String shopPhotoPath,
    required String paymentQrPath,
  }) async {
    final userCategory = category.trim();
    final userMarket = market.trim();

    final validCategory = _normalizeCategoryForLegacyServer(userCategory);
    final validMarket = userMarket.isNotEmpty ? userMarket : 'Aminabad';

    final fields = <String, String>{
      'shopName': shopName.trim(),
      'ownerName': ownerName.trim(),
      'mobile': mobile.trim(),
      'category': validCategory,
      'market': validMarket,
      'paymentUtrId': paymentUtrId.trim(),
    };

    final result = await _api.postMultipart(
      '/api/vendors/register',
      fields: fields,
      files: {
        'shopPhoto': shopPhotoPath,
        'paymentQr': paymentQrPath,
      },
    );

    final data = result['data'] as Map<String, dynamic>? ?? {};
    final token = data['token']?.toString();
    final vendor = data['vendor'] as Map<String, dynamic>?;

    if (token != null && vendor != null) {
      await _storage.saveSession(token: token, vendor: vendor);

      // Post-register: Patch the custom typed category & market onto vendor profile
      if (userCategory.isNotEmpty || userMarket.isNotEmpty) {
        try {
          final patchFields = <String, dynamic>{};
          if (userCategory.isNotEmpty) patchFields['category'] = userCategory;
          if (userMarket.isNotEmpty) patchFields['market'] = userMarket;

          final updated = await _api.patchJson(
            '/api/vendors/profile',
            token: token,
            body: patchFields,
          );
          final updatedVendor = updated['data']?['vendor'] as Map<String, dynamic>?;
          if (updatedVendor != null) {
            await _storage.saveSession(token: token, vendor: updatedVendor);
            if (result['data'] is Map) {
              (result['data'] as Map<String, dynamic>)['vendor'] = updatedVendor;
            }
          }
        } catch (_) {
          // Keep existing session if profile patch fails on legacy backend
        }
      }
    }

    return result;
  }

  Future<Map<String, dynamic>?> fetchMe() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return null;

    final result = await _api.getJson('/api/auth/me', token: token);
    final vendor = result['data']?['vendor'] as Map<String, dynamic>?;
    if (vendor == null) return null;

    await _storage.saveSession(token: token, vendor: vendor);
    return vendor;
  }

  Future<Map<String, dynamic>?> getStoredVendor() => _storage.getVendor();

  Future<bool> hasSession() async {
    final token = await _storage.getToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() => _storage.clear();

  Future<void> persistRememberLogin({
    required bool remember,
    required String identifier,
    required String password,
  }) async {
    if (remember) {
      await _storage.saveRememberedLogin(
        identifier: identifier,
        password: password,
      );
    } else {
      await _storage.clearRememberedLogin();
    }
  }

  Future<void> updateRememberedPassword(String password) =>
      _storage.updateRememberedPassword(password);

  Future<({bool enabled, String identifier, String password})>
      loadRememberedLogin() => _storage.getRememberedLogin();
}

String vendorStatus(Map<String, dynamic> vendor) =>
    vendor['status']?.toString() ?? '';

bool isVendorActive(Map<String, dynamic> vendor) =>
    vendorStatus(vendor) == 'active';

bool isVendorPending(Map<String, dynamic> vendor) =>
    vendorStatus(vendor) == 'pending';
