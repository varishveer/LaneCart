import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/app_categories.dart';
import '../config/device_id_store.dart';
import '../mock/home_mock_data.dart';

class WishlistService {
  WishlistService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, String>> _headers() async {
    final deviceId = await DeviceIdStore.get();
    return {
      'Content-Type': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  Future<List<HomeProduct>> fetchWishlist() async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/wishlist')
        .replace(queryParameters: {'deviceId': deviceId});

    final response = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to load wishlist'
            : 'Failed to load wishlist',
      );
    }

    return _mapItems(decoded['data']?['wishlist']?['items']);
  }

  Future<List<HomeProduct>> syncWishlist(List<HomeProduct> items) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/wishlist');

    final response = await _client
        .put(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'items': items.map(_toPayload).toList(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to sync wishlist'
            : 'Failed to sync wishlist',
      );
    }

    return _mapItems(decoded['data']?['wishlist']?['items']);
  }

  Future<bool> toggle(HomeProduct product) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri =
        Uri.parse('${ApiConfig.baseUrl}/api/customers/wishlist/toggle');

    final response = await _client
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'item': _toPayload(product),
          }),
        )
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to update wishlist'
            : 'Failed to update wishlist',
      );
    }

    return decoded['data']?['added'] == true;
  }

  Future<List<HomeProduct>> remove(HomeProduct product) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final productId = product.id ?? product.identity;
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/customers/wishlist/items/$productId',
    ).replace(queryParameters: {'deviceId': deviceId});

    final response = await _client
        .delete(uri, headers: await _headers())
        .timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to remove item'
            : 'Failed to remove item',
      );
    }

    return _mapItems(decoded['data']?['wishlist']?['items']);
  }

  Map<String, dynamic> _toPayload(HomeProduct product) {
    return {
      'productId': product.id ?? product.identity,
      'vendorId': product.vendorId,
      'shopId': product.shopId,
      'shopName': product.shopName,
      'name': product.name,
      'category': product.category,
      'categoryName': product.categoryName ?? product.category,
      'price': product.price,
      'minPrice': product.minPrice,
      'maxPrice': product.maxPrice,
      'imageUrl': product.imageUrl,
      'imageUrls': product.imageUrls,
      'market': product.market,
      'inStock': product.inStock,
      'customerVisible': product.customerVisible,
      'description': product.description,
      'details': product.details,
    };
  }

  List<HomeProduct> _mapItems(dynamic rows) {
    return (rows as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => _mapItem(Map<String, dynamic>.from(row)))
        .toList();
  }

  HomeProduct _mapItem(Map<String, dynamic> json) {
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

    return HomeProduct(
      id: json['productId']?.toString() ?? json['id']?.toString(),
      shopId: json['shopId']?.toString(),
      vendorId: json['vendorId']?.toString(),
      name: json['name']?.toString() ?? 'Product',
      shopName: json['shopName']?.toString() ?? 'Shop',
      category: browse,
      categoryName: categoryName.isNotEmpty ? categoryName : browse,
      price: (json['price'] as num?)?.round() ?? 0,
      minPrice: (json['minPrice'] as num?)?.round(),
      maxPrice: (json['maxPrice'] as num?)?.round(),
      imageColor: AppCategories.colorFor(browse),
      description: json['description']?.toString() ?? '',
      details: json['details']?.toString() ?? '',
      imageUrl: primary ?? (imageUrls.isNotEmpty ? imageUrls.first : null),
      imageUrls: imageUrls,
      market: json['market']?.toString() ?? 'Aminabad',
      inStock: json['inStock'] != false,
      customerVisible: json['customerVisible'] != false,
    );
  }
}
