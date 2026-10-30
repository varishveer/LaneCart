import 'package:flutter/material.dart';

import '../../features/home/marketplace_service.dart';
import '../../features/home/product_details_screen.dart';
import '../mock/home_mock_data.dart';

class ProductOpenService {
  ProductOpenService({MarketplaceService? marketplace})
      : _marketplace = marketplace ?? MarketplaceService();

  final MarketplaceService _marketplace;

  Future<HomeProduct?> fetchById(String productId) async {
    try {
      return await _marketplace.fetchProductById(productId);
    } catch (_) {
      return null;
    }
  }

  Future<bool> openById(BuildContext context, String productId) async {
    final product = await fetchById(productId);
    if (!context.mounted) return false;
    if (product == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product not found or no longer available.'),
        ),
      );
      return false;
    }
    await ProductDetailsScreen.open(
      context,
      product: product,
      catalog: [product],
    );
    return true;
  }
}
