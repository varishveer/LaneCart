import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';

class HomeService {
  HomeService({
    ApiClient? apiClient,
    AuthStorage? authStorage,
  })  : _api = apiClient ?? ApiClient(),
        _storage = authStorage ?? AuthStorage();

  final ApiClient _api;
  final AuthStorage _storage;

  Future<String> _token() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Please login again', statusCode: 401);
    }
    return token;
  }

  Future<Map<String, dynamic>> fetchHome() async {
    final result = await _api.getJson(
      '/api/vendors/home',
      token: await _token(),
    );
    return result['data'] as Map<String, dynamic>? ?? {};
  }

  Future<Map<String, dynamic>> createCategory(String name) async {
    final result = await _api.postJson(
      '/api/vendors/categories',
      token: await _token(),
      body: {'name': name},
    );
    return result['data']?['category'] as Map<String, dynamic>? ?? {};
  }

  Future<void> deleteCategory(String categoryId) async {
    await _api.deleteJson(
      '/api/vendors/categories/$categoryId',
      token: await _token(),
    );
  }
}
