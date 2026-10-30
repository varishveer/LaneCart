import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../mock/home_mock_data.dart';
import 'cart_store.dart';

class CartService {
  CartService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, String>> _headers() async {
    final deviceId = await DeviceIdStore.get();
    return {
      'Content-Type': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  Future<List<CartItem>> fetchCart() async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/cart')
        .replace(queryParameters: {'deviceId': deviceId});

    final response = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to load cart'
            : 'Failed to load cart',
      );
    }

    final items = (decoded['data']?['cart']?['items'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => _mapItem(Map<String, dynamic>.from(row)))
        .toList();
    return items;
  }

  Future<Map<String, dynamic>> fetchCheckoutQuote({String? couponCode}) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final params = <String, String>{'deviceId': deviceId};
    final code = couponCode?.trim() ?? '';
    if (code.isNotEmpty) {
      params['couponCode'] = code;
    }
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/customers/cart/checkout-quote',
    ).replace(queryParameters: params);

    final response = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to load checkout quote'
            : 'Failed to load checkout quote',
      );
    }

    return Map<String, dynamic>.from(
      decoded['data']?['quote'] as Map? ?? {},
    );
  }

  Future<void> deleteCart() async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/cart')
        .replace(queryParameters: {'deviceId': deviceId});

    final response = await _client
        .delete(uri, headers: await _headers())
        .timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to clear cart'
            : 'Failed to clear cart',
      );
    }
  }

  Future<List<CartItem>> syncCart({
    required List<CartItem> items,
    String? customerName,
    String? customerMobile,
    String market = 'Aminabad',
  }) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/cart');

    final response = await _client
        .put(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'customerName': customerName ?? 'Customer',
            'customerMobile': customerMobile ?? '',
            'market': market.split(',').first.trim(),
            'items': items.map(_itemToPayload).toList(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to sync cart'
            : 'Failed to sync cart',
      );
    }

    return (decoded['data']?['cart']?['items'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => _mapItem(Map<String, dynamic>.from(row)))
        .toList();
  }

    Future<Map<String, dynamic>> checkout({
    required List<CartItem> items,
    String? customerName,
    String? customerMobile,
    String market = 'Aminabad',
    String note = '',
    String paymentMethod = 'cod',
    String paymentStatus = 'cod',
    String? paymentDetail,
    String? paymentTransactionId,
    String? deliveryAddress,
    int platformFee = 0,
    int otherCharges = 0,
    String? couponCode,
  }) async {
    Future<Map<String, dynamic>> run() async {
      await ApiConfig.resolve();
      final deviceId = await DeviceIdStore.get();

      await syncCart(
        items: items,
        customerName: customerName,
        customerMobile: customerMobile,
        market: market,
      );

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/cart/checkout');
      final response = await _client
          .post(
            uri,
            headers: await _headers(),
            body: jsonEncode({
              'deviceId': deviceId,
              'customerName': customerName ?? 'Customer',
              'customerMobile': customerMobile ?? '',
              'market': market.split(',').first.trim(),
              'note': note,
              'paymentMethod': paymentMethod,
              'paymentStatus': paymentStatus,
              'paymentDetail': paymentDetail ?? '',
              'paymentTransactionId': paymentTransactionId ?? '',
              'deliveryAddress': deliveryAddress ?? '',
              'platformFee': platformFee,
              'otherCharges': otherCharges,
              'couponCode': couponCode ?? '',
            }),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? 'Failed to place order'
              : 'Failed to place order',
        );
      }

      return Map<String, dynamic>.from(
        decoded['data']?['order'] as Map? ?? {},
      );
    }

    try {
      return await run();
    } catch (error) {
      final raw = error.toString();
      final looksNetwork = raw.contains('SocketException') ||
          raw.contains('TimeoutException') ||
          raw.contains('Failed host lookup') ||
          raw.contains('Connection refused') ||
          raw.contains('ClientException') ||
          raw.contains('No backend reachable');
      if (!looksNetwork) rethrow;
      await ApiConfig.recover();
      return await run();
    }
  }

  Map<String, dynamic> _itemToPayload(CartItem item) {
    final product = item.product;
    return {
      'productId': product.id ?? product.identity,
      'vendorId': product.vendorId ?? '',
      'shopId': product.shopId ?? '',
      'shopName': product.shopName,
      'name': product.name,
      'category': product.category,
      'categoryName': product.categoryName ?? product.category,
      'price': product.price,
      'listedPrice': product.catalogListedPrice,
      'minPrice': product.minPrice,
      'maxPrice': product.maxPrice,
      'imageUrl': product.imageUrl ?? '',
      'imageUrls': product.imageUrls,
      'market': product.market,
      'inStock': product.inStock,
      'customerVisible': product.customerVisible,
      'size': product.selectedSize ?? '',
      'quantity': item.quantity,
    };
  }

  CartItem _mapItem(Map<String, dynamic> json) {
    final imageUrls = (json['imageUrls'] as List<dynamic>? ?? [])
        .map((item) => ApiConfig.resolveMediaUrl(item?.toString()))
        .whereType<String>()
        .where((url) => url.isNotEmpty)
        .toList();
    final primary = ApiConfig.resolveMediaUrl(json['imageUrl']?.toString());

    final product = HomeProduct(
      id: json['productId']?.toString(),
      vendorId: json['vendorId']?.toString(),
      shopId: json['shopId']?.toString(),
      name: json['name']?.toString() ?? 'Product',
      shopName: json['shopName']?.toString() ?? 'Shop',
      category: json['category']?.toString() ?? 'Crafts',
      categoryName: json['categoryName']?.toString(),
      price: (json['price'] as num?)?.round() ?? 0,
      listedPrice: (json['listedPrice'] as num?)?.round(),
      minPrice: (json['minPrice'] as num?)?.round(),
      maxPrice: (json['maxPrice'] as num?)?.round(),
      imageColor: const Color(0xFFE8F4FF),
      imageUrl: primary ?? (imageUrls.isNotEmpty ? imageUrls.first : null),
      imageUrls: imageUrls,
      market: json['market']?.toString() ?? 'Aminabad',
      inStock: json['inStock'] != false,
      customerVisible: json['customerVisible'] != false,
      selectedSize: json['size']?.toString(),
    );

    return CartItem(
      product: product,
      quantity: (json['quantity'] as num?)?.toInt().clamp(1, 99) ?? 1,
    );
  }
}
