import 'dart:convert';

import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';
import 'models/inventory_product.dart';

class InventoryService {
  InventoryService({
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

  Future<List<InventoryProduct>> fetchInventory() async {
    final result = await _api.getJson(
      '/api/vendors/inventory',
      token: await _token(),
    );
    final products = result['data']?['products'] as List<dynamic>? ?? [];
    return products
        .whereType<Map>()
        .map((item) => InventoryProduct.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<List<String>> fetchCategories() async {
    final result = await _api.getJson(
      '/api/vendors/categories',
      token: await _token(),
    );
    final categories = result['data']?['categories'] as List<dynamic>? ?? [];
    return categories
        .map((item) => (item as Map)['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
  }

  Future<InventoryProduct> createProduct({
    required String name,
    required String category,
    required int price,
    required int minPrice,
    required int maxPrice,
    String details = '',
    String description = '',
    int? stockLeft,
    bool inStock = true,
    List<String> availableSizes = const [],
    Map<String, int> sizeQuantities = const {},
    List<String> photoPaths = const [],
  }) async {
    final Map<String, dynamic> result;

    if (photoPaths.isNotEmpty) {
      final fields = <String, String>{
        'name': name,
        'category': category,
        'price': price.toString(),
        'minPrice': minPrice.toString(),
        'maxPrice': maxPrice.toString(),
        'details': details,
        'description': description,
        'inStock': inStock.toString(),
      };
      if (stockLeft != null) {
        fields['stockLeft'] = stockLeft.toString();
      }
      if (availableSizes.isNotEmpty) {
        fields['availableSizes'] = jsonEncode(availableSizes);
      }
      if (sizeQuantities.isNotEmpty) {
        fields['sizeQuantities'] = jsonEncode(sizeQuantities);
      }

      result = await _api.postMultipart(
        '/api/vendors/inventory',
        token: await _token(),
        fields: fields,
        filePaths: photoPaths,
        fileListField: 'productPhotos',
      );
    } else {
      final body = <String, dynamic>{
        'name': name,
        'category': category,
        'price': price,
        'minPrice': minPrice,
        'maxPrice': maxPrice,
        'details': details,
        'description': description,
        'stockLeft': stockLeft,
        'inStock': inStock,
      };
      if (availableSizes.isNotEmpty) {
        body['availableSizes'] = availableSizes;
      }
      if (sizeQuantities.isNotEmpty) {
        body['sizeQuantities'] = sizeQuantities;
      }

      result = await _api.postJson(
        '/api/vendors/inventory',
        token: await _token(),
        body: body,
      );
    }

    final product = result['data']?['product'] as Map<String, dynamic>?;
    if (product == null) {
      throw ApiException('Invalid product response from server');
    }
    return InventoryProduct.fromJson(product);
  }

  Future<InventoryProduct> updateProduct({
    required String productId,
    required String name,
    required String category,
    required int price,
    required int minPrice,
    required int maxPrice,
    String details = '',
    String description = '',
    int? stockLeft,
    bool inStock = true,
    List<String> availableSizes = const [],
    Map<String, int> sizeQuantities = const {},
    List<String> photoPaths = const [],
    List<String> keepImageUrls = const [],
  }) async {
    final fields = <String, String>{
      'name': name,
      'category': category,
      'price': price.toString(),
      'minPrice': minPrice.toString(),
      'maxPrice': maxPrice.toString(),
      'details': details,
      'description': description,
      'inStock': inStock.toString(),
      'keepImageUrls': jsonEncode(keepImageUrls),
      'availableSizes': jsonEncode(availableSizes),
      'sizeQuantities': jsonEncode(sizeQuantities),
    };
    if (stockLeft != null) {
      fields['stockLeft'] = stockLeft.toString();
    }

    final Map<String, dynamic> result;
    if (photoPaths.isNotEmpty) {
      result = await _api.patchMultipart(
        '/api/vendors/inventory/$productId',
        token: await _token(),
        fields: fields,
        filePaths: photoPaths,
        fileListField: 'productPhotos',
      );
    } else {
      result = await _api.patchMultipart(
        '/api/vendors/inventory/$productId',
        token: await _token(),
        fields: fields,
      );
    }

    final product = result['data']?['product'] as Map<String, dynamic>?;
    if (product == null) {
      throw ApiException('Invalid product response from server');
    }
    return InventoryProduct.fromJson(product);
  }

  Future<InventoryProduct> updateStock({
    required String productId,
    required bool inStock,
  }) async {
    final result = await _api.patchJson(
      '/api/vendors/inventory/$productId',
      token: await _token(),
      body: {'inStock': inStock},
    );
    final product = result['data']?['product'] as Map<String, dynamic>?;
    if (product == null) {
      throw ApiException('Invalid product response from server');
    }
    return InventoryProduct.fromJson(product);
  }

  Future<void> deleteProduct(String productId) async {
    await _api.deleteJson(
      '/api/vendors/inventory/$productId',
      token: await _token(),
    );
  }
}
