import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/brand/app_brand.dart';
import '../../core/config/api_config.dart';
import '../../core/config/app_categories.dart';
import '../../core/mock/home_mock_data.dart';

class MarketplaceService {
  MarketplaceService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<String>> fetchMarkets() async {
    try {
      await ApiConfig.resolve();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/markets');
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 6));
      final decoded = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final marketNames = (decoded['data']?['marketNames'] as List<dynamic>? ?? [])
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (marketNames.isNotEmpty) {
          return [
            AppBrand.allMarkets,
            ...marketNames.where((m) => m.toLowerCase() != 'all markets' && m.toLowerCase() != 'all'),
          ];
        }

        final marketsList = decoded['data']?['markets'] as List<dynamic>? ?? [];
        final namesFromMarkets = marketsList
            .map((item) {
              if (item is Map<String, dynamic>) {
                return item['name']?.toString().trim() ?? '';
              }
              return item.toString().trim();
            })
            .where((name) => name.isNotEmpty)
            .toList();
        if (namesFromMarkets.isNotEmpty) {
          return [
            AppBrand.allMarkets,
            ...namesFromMarkets.where((m) => m.toLowerCase() != 'all markets' && m.toLowerCase() != 'all'),
          ];
        }
      }
    } catch (_) {}
    return AppBrand.markets;
  }

  Future<List<String>> fetchCategories() async {
    try {
      await ApiConfig.resolve();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/categories');
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 6));
      final decoded = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final categoryNames = (decoded['data']?['categoryNames'] as List<dynamic>? ?? [])
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (categoryNames.isNotEmpty) return categoryNames;

        final categoriesList = decoded['data']?['categories'] as List<dynamic>? ?? [];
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
      }
    } catch (_) {}
    return AppCategories.names;
  }

  Future<List<HomeProduct>> fetchProducts({
    String market = 'Aminabad',
    String category = 'All',
    String? query,
    double? minPrice,
    double? maxPrice,
    bool inStockOnly = false,
  }) async {
    return _withConnectionRecover(
      () => _fetchProductsOnce(
        market: market,
        category: category,
        query: query,
        minPrice: minPrice,
        maxPrice: maxPrice,
        inStockOnly: inStockOnly,
      ),
    );
  }

  Future<List<HomeProduct>> _fetchProductsOnce({
    required String market,
    required String category,
    String? query,
    double? minPrice,
    double? maxPrice,
    required bool inStockOnly,
  }) async {
    await ApiConfig.resolve();
    final queryParams = <String, String>{
      'market': market,
    };
    if (category != AppCategories.all) {
      queryParams['categoryName'] = category;
    }
    final q = query?.trim();
    if (q != null && q.isNotEmpty) {
      queryParams['q'] = q;
    }
    if (minPrice != null && minPrice > 0) {
      queryParams['minPrice'] = minPrice.round().toString();
    }
    if (maxPrice != null && maxPrice < 10000) {
      queryParams['maxPrice'] = maxPrice.round().toString();
    }
    if (inStockOnly) {
      queryParams['inStockOnly'] = 'true';
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/products')
        .replace(queryParameters: queryParams);

    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map
          ? decoded['message']?.toString() ?? 'Failed to load products'
          : 'Failed to load products';
      throw Exception(message);
    }

    final rows = (decoded['data']?['products'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final products = rows.map(_mapProduct).toList();
    return products;
  }

  Future<HomeProduct> fetchProductById(String productId) async {
    await ApiConfig.resolve();
    final id = productId.trim();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/products/$id');

    final response = await _client.get(uri).timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map
          ? decoded['message']?.toString() ?? 'Product not found'
          : 'Product not found';
      throw Exception(message);
    }

    final row = decoded['data']?['product'];
    if (row is! Map) {
      throw Exception('Product not found');
    }
    return _mapProduct(Map<String, dynamic>.from(row));
  }

  Future<List<HomeShop>> fetchShops({String market = 'Aminabad'}) async {
    return _withConnectionRecover(() => _fetchShopsOnce(market: market));
  }

  Future<List<HomeShop>> _fetchShopsOnce({required String market}) async {
    await ApiConfig.resolve();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/shops')
        .replace(queryParameters: {'market': market});

    final response = await _client.get(uri).timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map
          ? decoded['message']?.toString() ?? 'Failed to load shops'
          : 'Failed to load shops';
      throw Exception(message);
    }

    final rows = (decoded['data']?['shops'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    return rows.map(_mapShop).toList();
  }

  Future<T> _withConnectionRecover<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (error) {
      if (!_looksLikeConnectionError(error)) rethrow;
      await ApiConfig.recover();
      return run();
    }
  }

  bool _looksLikeConnectionError(Object error) {
    final message = error.toString().toLowerCase();
    return message.contains('no backend reachable') ||
        message.contains('connection refused') ||
        message.contains('failed host lookup') ||
        message.contains('network is unreachable') ||
        message.contains('socketexception') ||
        message.contains('timed out') ||
        message.contains('connection closed') ||
        message.contains('connection reset');
  }

  HomeShop _mapShop(Map<String, dynamic> json) {
    final rawCategory = json['category']?.toString() ?? '';
    final browse = AppCategories.normalize(rawCategory);
    return HomeShop(
      id: json['id']?.toString(),
      shopId: json['shopId']?.toString(),
      name: json['shopName']?.toString() ?? 'Shop',
      category: rawCategory.isNotEmpty ? rawCategory : browse,
      browseCategory: browse,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.6,
      deliveryMins: (json['deliveryMins'] as num?)?.toInt() ?? 45,
      productCount: (json['productCount'] as num?)?.toInt() ?? 0,
      accentColor: AppCategories.colorFor(browse),
      tag: (json['productCount'] as num?)?.toInt() == 0 ? 'New' : 'Open',
      photoUrl: ApiConfig.resolveMediaUrl(json['shopPhotoUrl']?.toString()),
      market: json['market']?.toString() ?? 'Aminabad',
    );
  }

  HomeProduct _mapProduct(Map<String, dynamic> json) {
    final vendorCategory = json['category']?.toString() ?? '';
    final categoryName = json['categoryName']?.toString() ?? '';
    final browse = AppCategories.normalize(
      vendorCategory.isNotEmpty ? vendorCategory : categoryName,
    );
    final imageUrls = (json['imageUrls'] as List<dynamic>? ?? [])
        .map((item) => ApiConfig.resolveMediaUrl(item?.toString()))
        .whereType<String>()
        .where((url) => url.isNotEmpty)
        .toList();
    final primary = ApiConfig.resolveMediaUrl(json['imageUrl']?.toString());

    final rawSizes = (json['availableSizes'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .where((item) => item.isNotEmpty)
        .toList();

    final Map<String, int> sqMap = {};
    if (json['sizeQuantities'] is Map) {
      (json['sizeQuantities'] as Map).forEach((k, v) {
        final keyStr = k.toString().trim();
        final valNum = (v as num?)?.toInt() ?? 0;
        if (keyStr.isNotEmpty) {
          sqMap[keyStr] = valNum;
        }
      });
    }

    return HomeProduct(
      id: json['id']?.toString(),
      shopId: json['shopId']?.toString(),
      vendorId: json['vendorId']?.toString(),
      name: json['name']?.toString() ?? 'Product',
      shopName: json['shopName']?.toString() ?? 'Shop',
      category: browse,
      categoryName: categoryName.isNotEmpty ? categoryName : browse,
      price: (json['price'] as num?)?.round() ?? 0,
      listedPrice: (json['price'] as num?)?.round(),
      minPrice: (json['minPrice'] as num?)?.round(),
      maxPrice: (json['maxPrice'] as num?)?.round(),
      imageColor: AppCategories.colorFor(browse),
      description: json['description']?.toString() ?? '',
      details: json['details']?.toString() ?? '',
      imageUrl: primary ?? (imageUrls.isNotEmpty ? imageUrls.first : null),
      imageUrls: imageUrls,
      availableSizes: rawSizes.isNotEmpty ? rawSizes : sqMap.keys.toList(),
      sizeQuantities: sqMap,
      stockLeft: (json['stockLeft'] as num?)?.toInt(),
      market: json['market']?.toString() ?? 'Aminabad',
      inStock: json['inStock'] != false,
      customerVisible: json['customerVisible'] != false,
    );
  }
}
