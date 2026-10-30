import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../profile/profile_store.dart';

class ProductReviewItem {
  const ProductReviewItem({
    required this.id,
    required this.customerName,
    required this.rating,
    required this.comment,
    this.verifiedPurchase = true,
    this.createdAt,
  });

  final String id;
  final String customerName;
  final int rating;
  final String comment;
  final bool verifiedPurchase;
  final DateTime? createdAt;

  factory ProductReviewItem.fromJson(Map<String, dynamic> json) {
    return ProductReviewItem(
      id: json['id']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Verified Buyer',
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: json['comment']?.toString() ?? '',
      verifiedPurchase: json['verifiedPurchase'] != false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

class ProductReviewSummary {
  const ProductReviewSummary({
    required this.productId,
    required this.averageRating,
    required this.reviewCount,
    required this.reviews,
  });

  final String productId;
  final double averageRating;
  final int reviewCount;
  final List<ProductReviewItem> reviews;
}

class ReviewService extends ChangeNotifier {
  ReviewService._();

  static final ReviewService instance = ReviewService._();

  final http.Client _client = http.Client();

  /// Cache of reviewed order items: "productId_orderId" -> rating
  final Map<String, int> _myReviews = {};

  bool isReviewed(String productId, String orderId) {
    final key = '${productId.trim()}_${orderId.trim()}';
    return _myReviews.containsKey(key);
  }

  int? getMyRating(String productId, String orderId) {
    final key = '${productId.trim()}_${orderId.trim()}';
    return _myReviews[key];
  }

  Future<ProductReviewSummary> fetchProductReviews(String productId) async {
    final pId = productId.trim();
    if (pId.isEmpty) {
      return const ProductReviewSummary(
        productId: '',
        averageRating: 5.0,
        reviewCount: 0,
        reviews: [],
      );
    }

    try {
      await ApiConfig.resolve();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/products/$pId/reviews');
      final response = await _client.get(uri).timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = decoded['data'] as Map<String, dynamic>? ?? {};
        final avgRating = (data['averageRating'] as num?)?.toDouble() ?? 5.0;
        final revCount = (data['reviewCount'] as num?)?.toInt() ?? 0;
        final rawList = data['reviews'] as List<dynamic>? ?? [];

        final reviews = rawList
            .whereType<Map>()
            .map((item) => ProductReviewItem.fromJson(Map<String, dynamic>.from(item)))
            .toList();

        return ProductReviewSummary(
          productId: pId,
          averageRating: avgRating,
          reviewCount: revCount,
          reviews: reviews,
        );
      }
    } catch (_) {}

    return const ProductReviewSummary(
      productId: '',
      averageRating: 5.0,
      reviewCount: 0,
      reviews: [],
    );
  }

  Future<void> submitReview({
    required String productId,
    required String orderId,
    required int rating,
    required String comment,
    String? customerName,
  }) async {
    final pId = productId.trim();
    final ordId = orderId.trim();
    if (pId.isEmpty || ordId.isEmpty) {
      throw Exception('Invalid product or order ID');
    }

    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final name = customerName ?? ProfileStore.instance.name;

    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/products/$pId/reviews');
    final response = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'orderId': ordId,
            'deviceId': deviceId,
            'rating': rating,
            'comment': comment,
            'customerName': name,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = decoded is Map
          ? decoded['message']?.toString() ?? 'Failed to submit review'
          : 'Failed to submit review';
      throw Exception(msg);
    }

    final key = '${pId}_$ordId';
    _myReviews[key] = rating;
    notifyListeners();
  }

  Future<void> fetchMyReviews() async {
    try {
      await ApiConfig.resolve();
      final deviceId = await DeviceIdStore.get();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/reviews/my?deviceId=$deviceId');
      final response = await _client.get(uri).timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final rawList = decoded['data']?['reviews'] as List<dynamic>? ?? [];
        for (final item in rawList) {
          if (item is Map) {
            final pId = item['productId']?.toString() ?? '';
            final ordId = item['orderId']?.toString() ?? '';
            final rating = (item['rating'] as num?)?.toInt() ?? 5;
            if (pId.isNotEmpty && ordId.isNotEmpty) {
              _myReviews['${pId}_$ordId'] = rating;
            }
          }
        }
        notifyListeners();
      }
    } catch (_) {}
  }
}
