import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class InventoryProduct {
  const InventoryProduct({
    required this.id,
    required this.name,
    required this.details,
    required this.category,
    required this.price,
    required this.imageColor,
    this.minPrice,
    this.maxPrice,
    this.description,
    this.imageUrl,
    this.imageUrls = const [],
    this.availableSizes = const [],
    this.sizeQuantities = const {},
    this.stockLeft,
    this.inStock = true,
  });

  final String id;
  final String name;
  final String details;
  final String category;
  /// Average / listed selling price.
  final int price;
  final int? minPrice;
  final int? maxPrice;
  final Color imageColor;
  final String? description;
  final String? imageUrl;
  final List<String> imageUrls;
  final List<String> availableSizes;
  final Map<String, int> sizeQuantities;
  final int? stockLeft;
  final bool inStock;

  bool get outOfStock => !inStock;

  List<String> get photoUrls {
    if (imageUrls.isNotEmpty) return imageUrls;
    if (imageUrl != null && imageUrl!.isNotEmpty) return [imageUrl!];
    return [];
  }

  List<Color> get previewImages {
    return [
      imageColor,
      Color.alphaBlend(Colors.white.withValues(alpha: 0.28), imageColor),
      Color.alphaBlend(AppColors.primaryPurple.withValues(alpha: 0.10), imageColor),
      Color.alphaBlend(AppColors.primaryPurple.withValues(alpha: 0.18), imageColor),
    ];
  }

  factory InventoryProduct.fromJson(Map<String, dynamic> json) {
    final category = json['categoryName']?.toString() ?? 'General';
    final price = (json['price'] as num?)?.round() ?? 0;
    final minRaw = (json['minPrice'] as num?)?.round();
    final maxRaw = (json['maxPrice'] as num?)?.round();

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

    return InventoryProduct(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Product',
      details: json['details']?.toString().isNotEmpty == true
          ? json['details'].toString()
          : category,
      category: category,
      price: price,
      minPrice: minRaw,
      maxPrice: maxRaw,
      imageColor: inventoryColorForCategory(category),
      description: json['description']?.toString(),
      imageUrl: json['imageUrl']?.toString(),
      imageUrls: (json['imageUrls'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .where((url) => url.isNotEmpty)
          .toList(),
      availableSizes: rawSizes.isNotEmpty ? rawSizes : sqMap.keys.toList(),
      sizeQuantities: sqMap,
      stockLeft: (json['stockLeft'] as num?)?.toInt(),
      inStock: json['inStock'] != false,
    );
  }

  InventoryProduct copyWith({
    String? name,
    String? details,
    String? category,
    int? price,
    int? minPrice,
    int? maxPrice,
    String? description,
    String? imageUrl,
    List<String>? imageUrls,
    List<String>? availableSizes,
    Map<String, int>? sizeQuantities,
    int? stockLeft,
    bool? inStock,
  }) {
    return InventoryProduct(
      id: id,
      name: name ?? this.name,
      details: details ?? this.details,
      category: category ?? this.category,
      price: price ?? this.price,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      imageColor: imageColor,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      availableSizes: availableSizes ?? this.availableSizes,
      sizeQuantities: sizeQuantities ?? this.sizeQuantities,
      stockLeft: stockLeft ?? this.stockLeft,
      inStock: inStock ?? this.inStock,
    );
  }
}

Color inventoryColorForCategory(String category) {
  return switch (category) {
    'Kurtas' => const Color(0xFFF5F0E8),
    'Sarees' => const Color(0xFFFFF3E0),
    'Suits' => const Color(0xFFE8EAF6),
    'Dupattas' => const Color(0xFFFCE4EC),
    'Fabrics' => const Color(0xFFE0F2F1),
    'Necklaces' => const Color(0xFFFFF8E1),
    'Earrings' => const Color(0xFFFFF3E0),
    'Bangles' => const Color(0xFFF3E5F5),
    'Rings' => const Color(0xFFE8F5E9),
    'Jewelry Sets' => const Color(0xFFFFECB3),
    'Wall Decor' => const Color(0xFFEFEBE9),
    'Showpieces' => const Color(0xFFECEFF1),
    'Lamps' => const Color(0xFFFFF9C4),
    'Vases' => const Color(0xFFE1F5FE),
    'Festive Decor' => const Color(0xFFFFEBEE),
    'Toys' => const Color(0xFFE3F2FD),
    'Games' => const Color(0xFFF1F8E9),
    'Gift Hampers' => const Color(0xFFFCE4EC),
    'Souvenirs' => const Color(0xFFF9FBE7),
    'Return Gifts' => const Color(0xFFEDE7F6),
    'Handicrafts' => const Color(0xFFE8F5E9),
    'Jewelry' => const Color(0xFFFFF8E1),
    'Home Decor' => const Color(0xFFEFEBE9),
    _ => const Color(0xFFF3E5F5),
  };
}
