import 'package:flutter/material.dart';

import '../config/app_categories.dart';
import '../mock/enquiry_mock_data.dart';
import '../mock/home_mock_data.dart';

/// Builds a cart-ready product row from a found enquiry match.
abstract final class EnquiryCartProduct {
  static HomeProduct fromEnquiry(EnquiryItem enquiry) {
    final price = enquiry.orderPrice ?? 0;
    final imageUrl = enquiry.photoPath;
    final details = [
      if (enquiry.orderMatchNote != null && enquiry.orderMatchNote!.isNotEmpty)
        enquiry.orderMatchNote!,
      if (enquiry.responseNote != null && enquiry.responseNote!.isNotEmpty)
        enquiry.responseNote!,
    ].join('\n');

    return HomeProduct(
      id: 'enquiry-${enquiry.id}',
      vendorId: 'enquiry-match',
      shopId: 'enquiry',
      name: enquiry.productName,
      shopName: 'Lane Cart Enquiry',
      category: AppCategories.decorativeItems,
      categoryName: 'Enquiry match',
      price: price,
      minPrice: price,
      maxPrice: price,
      imageColor: enquiry.accentColor ?? const Color(0xFFE8F4FF),
      description: enquiry.description,
      details: details.isNotEmpty ? details : enquiry.description,
      imageUrl: imageUrl,
      imageUrls: imageUrl != null && imageUrl.isNotEmpty ? [imageUrl] : const [],
      market: enquiry.market.split(',').first.trim(),
      inStock: true,
      customerVisible: true,
    );
  }

  static bool isEnquiryProductId(String? productId) {
    return productId?.trim().toLowerCase().startsWith('enquiry-') == true;
  }

  static String? enquiryIdFromProductId(String? productId) {
    if (!isEnquiryProductId(productId)) return null;
    return productId!.trim().substring('enquiry-'.length);
  }
}
