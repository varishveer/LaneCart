import 'package:flutter/material.dart';

import '../config/app_categories.dart';

class HomeCategory {
  const HomeCategory({
    required this.name,
    required this.icon,
  });

  final String name;
  final IconData icon;
}

class HomeShop {
  const HomeShop({
    required this.name,
    required this.category,
    required this.browseCategory,
    required this.rating,
    required this.deliveryMins,
    required this.productCount,
    required this.accentColor,
    required this.tag,
    this.id,
    this.shopId,
    this.photoUrl,
    this.market = 'Aminabad',
  });

  final String? id;
  final String? shopId;
  final String name;
  final String category;
  final String browseCategory;
  final double rating;
  final int deliveryMins;
  final int productCount;
  final Color accentColor;
  final String tag;
  final String? photoUrl;
  final String market;

  String get identity =>
      id?.isNotEmpty == true ? id! : (shopId ?? name);
}

class HomeProduct {
  const HomeProduct({
    required this.name,
    required this.shopName,
    required this.category,
    required this.price,
    required this.imageColor,
    this.listedPrice,
    this.id,
    this.shopId,
    this.vendorId,
    this.badge,
    this.description = '',
    this.details = '',
    this.imageUrl,
    this.imageUrls = const [],
    this.availableSizes = const [],
    this.sizeQuantities = const {},
    this.selectedSize,
    this.stockLeft,
    this.market = 'Aminabad',
    this.categoryName,
    this.inStock = true,
    this.customerVisible = true,
    this.minPrice,
    this.maxPrice,
  });

  final String? id;
  final String? shopId;
  final String? vendorId;
  final String name;
  final String shopName;
  final String category;
  final String? categoryName;
  final int price;
  /// Vendor average listed price — stays fixed when [price] is a customer offer.
  final int? listedPrice;
  final Color imageColor;
  final String? badge;
  final String description;
  final String details;
  final String? imageUrl;
  final List<String> imageUrls;
  final List<String> availableSizes;
  final Map<String, int> sizeQuantities;
  final String? selectedSize;
  final int? stockLeft;
  final String market;
  final bool inStock;
  final bool customerVisible;
  /// Vendor bargain floor (optional). When null, UI derives ~80% of listed.
  final int? minPrice;
  /// Vendor bargain ceiling (optional). When null, UI derives ~120% of listed.
  final int? maxPrice;

  bool get isPurchasable => inStock && customerVisible;

  /// Offline seeded catalog (`mock-1`, …) — never orderable.
  bool get isMockCatalog {
    final rawId = id?.trim().toLowerCase() ?? '';
    if (rawId.startsWith('mock-')) return true;
    if (rawId.startsWith('mock_')) return true;
    return false;
  }

  /// In-stock live product that may go into the cart / checkout.
  bool get canAddToCart => isPurchasable && !isMockCatalog;

  /// Catalog listed / average price for bargain slider (not cart offer price).
  int get catalogListedPrice {
    final listed = listedPrice ?? price;
    return listed < 1 ? 1 : listed;
  }

  String get displayCategory => categoryName?.trim().isNotEmpty == true
      ? categoryName!
      : category;

  List<String> get galleryUrls {
    if (imageUrls.isNotEmpty) return imageUrls;
    if (imageUrl != null && imageUrl!.isNotEmpty) return [imageUrl!];
    return const [];
  }

  /// Up to 4 photos for product-details swipe. Fills placeholders only when
  /// the product has no image URLs at all (e.g. local mocks).
  List<String> get detailGallery {
    final existing = galleryUrls.take(4).toList();
    if (existing.isNotEmpty) return existing;
    final seed = identity.hashCode.abs();
    return List.generate(
      4,
      (i) => 'https://picsum.photos/seed/lanecart${seed}_$i/800/1000',
    );
  }

  String get identity {
    final base = id?.isNotEmpty == true ? id! : '$shopName::$name';
    if (selectedSize != null && selectedSize!.trim().isNotEmpty) {
      return '$base::size-${selectedSize!.trim()}';
    }
    return base;
  }

  List<String> get effectiveAvailableSizes {
    if (availableSizes.isNotEmpty) return availableSizes;
    if (sizeQuantities.isNotEmpty) return sizeQuantities.keys.toList();
    final cat = (categoryName ?? category).toLowerCase();
    final nm = name.toLowerCase();
    if (cat.contains('shoe') ||
        cat.contains('footwear') ||
        cat.contains('sneaker') ||
        nm.contains('shoe') ||
        nm.contains('sneaker')) {
      return const ['6', '7', '8', '9', '10'];
    }
    if (cat.contains('cloth') ||
        cat.contains('fashion') ||
        cat.contains('shirt') ||
        cat.contains('pant') ||
        cat.contains('jeans') ||
        cat.contains('wear') ||
        cat.contains('apparel') ||
        nm.contains('shirt') ||
        nm.contains('t-shirt') ||
        nm.contains('kurti') ||
        nm.contains('saree') ||
        nm.contains('dress') ||
        nm.contains('pant') ||
        nm.contains('jeans')) {
      return const ['S', 'M', 'L', 'XL', 'XXL'];
    }
    return const [];
  }

  bool get hasSizes => effectiveAvailableSizes.isNotEmpty;

  HomeProduct copyWith({
    String? id,
    String? shopId,
    String? vendorId,
    String? name,
    String? shopName,
    String? category,
    String? categoryName,
    int? price,
    int? listedPrice,
    Color? imageColor,
    String? badge,
    String? description,
    String? details,
    String? imageUrl,
    List<String>? imageUrls,
    List<String>? availableSizes,
    Map<String, int>? sizeQuantities,
    String? selectedSize,
    int? stockLeft,
    String? market,
    bool? inStock,
    bool? customerVisible,
    int? minPrice,
    int? maxPrice,
  }) {
    return HomeProduct(
      id: id ?? this.id,
      shopId: shopId ?? this.shopId,
      vendorId: vendorId ?? this.vendorId,
      name: name ?? this.name,
      shopName: shopName ?? this.shopName,
      category: category ?? this.category,
      categoryName: categoryName ?? this.categoryName,
      price: price ?? this.price,
      listedPrice: listedPrice ?? this.listedPrice,
      imageColor: imageColor ?? this.imageColor,
      badge: badge ?? this.badge,
      description: description ?? this.description,
      details: details ?? this.details,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      availableSizes: availableSizes ?? this.availableSizes,
      sizeQuantities: sizeQuantities ?? this.sizeQuantities,
      selectedSize: selectedSize ?? this.selectedSize,
      stockLeft: stockLeft ?? this.stockLeft,
      market: market ?? this.market,
      inStock: inStock ?? this.inStock,
      customerVisible: customerVisible ?? this.customerVisible,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'shopId': shopId,
        'vendorId': vendorId,
        'name': name,
        'shopName': shopName,
        'category': category,
        'categoryName': categoryName,
        'price': price,
        'listedPrice': listedPrice ?? price,
        'minPrice': minPrice,
        'maxPrice': maxPrice,
        'imageColor': imageColor.toARGB32(),
        'badge': badge,
        'description': description,
        'details': details,
        'imageUrl': imageUrl,
        'imageUrls': imageUrls,
        'availableSizes': availableSizes,
        'sizeQuantities': sizeQuantities,
        'selectedSize': selectedSize,
        'stockLeft': stockLeft,
        'market': market,
        'inStock': inStock,
        'customerVisible': customerVisible,
      };

  factory HomeProduct.fromJson(Map<String, dynamic> json) {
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
      category: json['category']?.toString() ?? '',
      categoryName: json['categoryName']?.toString(),
      price: (json['price'] as num?)?.round() ?? 0,
      listedPrice: (json['listedPrice'] as num?)?.round() ??
          (json['price'] as num?)?.round(),
      minPrice: (json['minPrice'] as num?)?.round(),
      maxPrice: (json['maxPrice'] as num?)?.round(),
      imageColor: json['imageColor'] != null
          ? Color(json['imageColor'] as int)
          : const Color(0xFFF3E5F5),
      badge: json['badge']?.toString(),
      description: json['description']?.toString() ?? '',
      details: json['details']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      imageUrls: (json['imageUrls'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .toList(),
      availableSizes: rawSizes.isNotEmpty ? rawSizes : sqMap.keys.toList(),
      sizeQuantities: sqMap,
      selectedSize: json['selectedSize']?.toString(),
      stockLeft: (json['stockLeft'] as num?)?.toInt(),
      market: json['market']?.toString() ?? 'Aminabad',
      inStock: json['inStock'] != false,
      customerVisible: json['customerVisible'] != false,
    );
  }

  bool belongsToShop(HomeShop shop) {
    if (shop.id != null &&
        vendorId != null &&
        vendorId == shop.id) {
      return true;
    }
    if (shop.shopId != null &&
        shopId != null &&
        shopId == shop.shopId) {
      return true;
    }
    return shopName.trim().toLowerCase() == shop.name.trim().toLowerCase();
  }

  /// Same browse category, excluding this product — up to [limit].
  static List<HomeProduct> similarInCategory(
    HomeProduct product,
    List<HomeProduct> catalog, {
    int limit = 4,
  }) {
    return catalog
        .where(
          (item) =>
              item.identity != product.identity &&
              item.category == product.category,
        )
        .take(limit)
        .toList();
  }
}

abstract final class HomeMockData {
  static const location = 'Aminabad, Lucknow';

  static List<HomeCategory> get categories => AppCategories.currentChips;

  static List<HomeCategory> get exploreCategories => AppCategories.explore;

  static const shops = [
    HomeShop(
      name: 'Nawab Fabrics',
      category: 'Chikan & Embroidery',
      browseCategory: AppCategories.chikanAndEmbroidery,
      rating: 4.8,
      deliveryMins: 35,
      productCount: 42,
      accentColor: Color(0xFFE8D9FF),
      tag: 'Popular',
    ),
    HomeShop(
      name: 'Royal Chikan House',
      category: 'Chikan & Embroidery',
      browseCategory: AppCategories.chikanAndEmbroidery,
      rating: 4.7,
      deliveryMins: 40,
      productCount: 36,
      accentColor: Color(0xFFDDF5EE),
      tag: 'Heritage',
    ),
    HomeShop(
      name: 'Ada Boutique',
      category: "Women's Clothing",
      browseCategory: AppCategories.womensFashion,
      rating: 4.6,
      deliveryMins: 38,
      productCount: 31,
      accentColor: Color(0xFFF7ECFF),
      tag: 'Trending',
    ),
    HomeShop(
      name: 'Heritage Weaves',
      category: "Women's Clothing",
      browseCategory: AppCategories.womensFashion,
      rating: 4.4,
      deliveryMins: 48,
      productCount: 22,
      accentColor: Color(0xFFFFF4DE),
      tag: 'Boutique',
    ),
    HomeShop(
      name: 'Gift Lane Toys',
      category: 'Toys & Gift Shop',
      browseCategory: AppCategories.toysAndGifts,
      rating: 4.6,
      deliveryMins: 45,
      productCount: 28,
      accentColor: Color(0xFFFFF0D6),
      tag: 'Kids',
    ),
    HomeShop(
      name: 'Aminabad Crafts',
      category: 'Decorative Items',
      browseCategory: AppCategories.decorativeItems,
      rating: 4.6,
      deliveryMins: 45,
      productCount: 28,
      accentColor: Color(0xFFEAF8F2),
      tag: 'Handmade',
    ),
    HomeShop(
      name: 'Zari & Pearl Studio',
      category: 'Artificial Jewelry & Accessories',
      browseCategory: AppCategories.artificialJewelry,
      rating: 4.5,
      deliveryMins: 50,
      productCount: 24,
      accentColor: Color(0xFFE7F0FF),
      tag: 'Premium',
    ),
    HomeShop(
      name: 'Chikan Mahal',
      category: 'Chikan & Embroidery',
      browseCategory: AppCategories.chikanAndEmbroidery,
      rating: 4.7,
      deliveryMins: 42,
      productCount: 39,
      accentColor: Color(0xFFEAF8F2),
      tag: 'Classic',
    ),
  ];

  static const products = [
    HomeProduct(
      id: 'mock-1',
      name: 'Lucknowi Chikan Kurta',
      shopName: 'Nawab Fabrics',
      category: AppCategories.chikanAndEmbroidery,
      categoryName: AppCategories.chikanAndEmbroidery,
      price: 1299,
      imageColor: Color(0xFFE8F4FF),
      badge: 'Bestseller',
      description:
          'Soft cotton Lucknowi chikan kurta with delicate hand embroidery.',
      details:
          'Fabric: Cotton\nWork: Hand chikankari\nFit: Regular\nCare: Gentle wash',
      stockLeft: 12,
    ),
    HomeProduct(
      id: 'mock-2',
      name: 'Chikankari Dupatta',
      shopName: 'Nawab Fabrics',
      category: AppCategories.chikanAndEmbroidery,
      categoryName: AppCategories.chikanAndEmbroidery,
      price: 699,
      imageColor: Color(0xFFF3ECFF),
      badge: 'Trending',
      description: 'Classic chikankari dupatta to pair with kurtas and suits.',
      details: 'Fabric: Cotton\nWork: Shadow stitch\nSize: Standard',
      stockLeft: 15,
    ),
    HomeProduct(
      id: 'mock-3',
      name: 'White Shadow Work Stole',
      shopName: 'Chikan Mahal',
      category: AppCategories.chikanAndEmbroidery,
      categoryName: AppCategories.chikanAndEmbroidery,
      price: 849,
      imageColor: Color(0xFFEAF8F2),
      description: 'White shadow-work stole with fine Lucknowi craftsmanship.',
      details: 'Fabric: Mulmul\nWork: Shadow chikan\nColor: White',
      stockLeft: 11,
    ),
    HomeProduct(
      id: 'mock-4',
      name: 'Floral Chikan Scarf',
      shopName: 'Nawab Fabrics',
      category: AppCategories.chikanAndEmbroidery,
      categoryName: AppCategories.chikanAndEmbroidery,
      price: 599,
      imageColor: Color(0xFFEEF2FF),
      description: 'Floral motif chikan scarf for casual and festive looks.',
      details: 'Fabric: Soft cotton\nMotif: Floral\nLength: Medium',
      stockLeft: 18,
    ),
    HomeProduct(
      id: 'mock-5',
      name: 'Embroidered Anarkali Kurta',
      shopName: 'Ada Boutique',
      category: AppCategories.womensFashion,
      categoryName: AppCategories.womensFashion,
      price: 1899,
      imageColor: Color(0xFFF3E8FF),
      description: 'Flowy anarkali kurta with fine thread work for festive wear.',
      details: 'Fabric: Georgette blend\nLength: Long\nOccasion: Festive',
      stockLeft: 8,
    ),
    HomeProduct(
      id: 'mock-6',
      name: 'Everyday Cotton Kurta',
      shopName: 'Ada Boutique',
      category: AppCategories.womensFashion,
      categoryName: AppCategories.womensFashion,
      price: 999,
      imageColor: Color(0xFFEDE4FF),
      description: 'Lightweight daily-wear cotton kurta with subtle neckline.',
      details: 'Fabric: Soft cotton\nFit: Relaxed\nCare: Machine wash',
      stockLeft: 20,
    ),
    HomeProduct(
      id: 'mock-7',
      name: 'Handwoven Silk Saree',
      shopName: 'Heritage Weaves',
      category: AppCategories.womensFashion,
      categoryName: AppCategories.womensFashion,
      price: 3499,
      imageColor: Color(0xFFEAF8F2),
      description: 'Handwoven silk saree with heritage Lucknowi detailing.',
      details: 'Fabric: Pure silk\nBorder: Contrast\nBlouse: Unstitched',
      stockLeft: 5,
    ),
    HomeProduct(
      id: 'mock-8',
      name: 'Soft Georgette Saree',
      shopName: 'Heritage Weaves',
      category: AppCategories.womensFashion,
      categoryName: AppCategories.womensFashion,
      price: 2199,
      imageColor: Color(0xFFE8F7F1),
      description: 'Easy-drape georgette saree with light embroidery.',
      details: 'Fabric: Georgette\nWeight: Light\nCare: Dry clean',
      stockLeft: 9,
    ),
    HomeProduct(
      id: 'mock-9',
      name: 'Wooden Toy Train',
      shopName: 'Gift Lane Toys',
      category: AppCategories.toysAndGifts,
      categoryName: AppCategories.toysAndGifts,
      price: 549,
      imageColor: Color(0xFFFFF4E5),
      badge: 'New',
      description: 'Hand-finished wooden toy train for kids.',
      details: 'Material: Wood\nAge: 3+\nFinish: Natural',
      stockLeft: 14,
    ),
    HomeProduct(
      id: 'mock-10',
      name: 'Festive Gift Hamper',
      shopName: 'Gift Lane Toys',
      category: AppCategories.toysAndGifts,
      categoryName: AppCategories.toysAndGifts,
      price: 899,
      imageColor: Color(0xFFFFF0D6),
      description: 'Curated gift hamper for celebrations and gifting.',
      details: 'Contents: Assorted\nPackaging: Gift wrap\nOccasion: Festive',
      stockLeft: 10,
    ),
    HomeProduct(
      id: 'mock-11',
      name: 'Soft Plush Bear',
      shopName: 'Gift Lane Toys',
      category: AppCategories.toysAndGifts,
      categoryName: AppCategories.toysAndGifts,
      price: 399,
      imageColor: Color(0xFFFFEFD8),
      description: 'Soft plush bear perfect for kids and gifting.',
      details: 'Material: Soft fabric\nSize: Medium\nCare: Hand wash',
      stockLeft: 22,
    ),
    HomeProduct(
      id: 'mock-12',
      name: 'Return Gift Pack',
      shopName: 'Gift Lane Toys',
      category: AppCategories.toysAndGifts,
      categoryName: AppCategories.toysAndGifts,
      price: 299,
      imageColor: Color(0xFFFFF6E8),
      description: 'Compact return gift pack for parties and events.',
      details: 'Pack: Set of 1\nTheme: Party\nAge: 4+',
      stockLeft: 30,
    ),
    HomeProduct(
      id: 'mock-13',
      name: 'Brass Home Decor Set',
      shopName: 'Aminabad Crafts',
      category: AppCategories.decorativeItems,
      categoryName: AppCategories.decorativeItems,
      price: 899,
      imageColor: Color(0xFFEFFAF3),
      badge: 'New',
      description: 'Hand-finished brass decor set for traditional homes.',
      details: 'Material: Brass\nPieces: 3\nFinish: Antique polish',
      stockLeft: 10,
    ),
    HomeProduct(
      id: 'mock-14',
      name: 'Wooden Carved Tray',
      shopName: 'Aminabad Crafts',
      category: AppCategories.decorativeItems,
      categoryName: AppCategories.decorativeItems,
      price: 749,
      imageColor: Color(0xFFFFF0D6),
      description: 'Hand-carved wooden tray with local craft detailing.',
      details: 'Material: Sheesham wood\nFinish: Natural\nUse: Serving/decor',
      stockLeft: 14,
    ),
    HomeProduct(
      id: 'mock-15',
      name: 'Handcrafted Diya Pair',
      shopName: 'Aminabad Crafts',
      category: AppCategories.decorativeItems,
      categoryName: AppCategories.decorativeItems,
      price: 399,
      imageColor: Color(0xFFFFEFD8),
      description: 'Decorative diya pair crafted for festive settings.',
      details: 'Material: Metal\nSet: 2 pieces\nFinish: Gold tone',
      stockLeft: 25,
    ),
    HomeProduct(
      id: 'mock-16',
      name: 'Ceramic Display Bowl',
      shopName: 'Aminabad Crafts',
      category: AppCategories.decorativeItems,
      categoryName: AppCategories.decorativeItems,
      price: 549,
      imageColor: Color(0xFFFFF6E8),
      description: 'Artisan ceramic bowl ideal for display and gifting.',
      details: 'Material: Ceramic\nFinish: Gloss\nCare: Wipe clean',
      stockLeft: 16,
    ),
    HomeProduct(
      id: 'mock-17',
      name: 'Pearl Drop Earrings',
      shopName: 'Zari & Pearl Studio',
      category: AppCategories.artificialJewelry,
      categoryName: AppCategories.artificialJewelry,
      price: 799,
      imageColor: Color(0xFFFFEEF5),
      description: 'Elegant pearl drop earrings for festive and daily wear.',
      details: 'Material: Alloy + pearl\nClosure: Push back\nFinish: Gold tone',
      stockLeft: 13,
    ),
    HomeProduct(
      id: 'mock-18',
      name: 'Kundan Stud Set',
      shopName: 'Zari & Pearl Studio',
      category: AppCategories.artificialJewelry,
      categoryName: AppCategories.artificialJewelry,
      price: 1199,
      imageColor: Color(0xFFE7F0FF),
      badge: 'Premium',
      description: 'Classic kundan studs with soft shine and light weight.',
      details: 'Material: Kundan work\nStyle: Studs\nOccasion: Festive',
      stockLeft: 8,
    ),
    HomeProduct(
      id: 'mock-19',
      name: 'Meenakari Bangle Pair',
      shopName: 'Zari & Pearl Studio',
      category: AppCategories.artificialJewelry,
      categoryName: AppCategories.artificialJewelry,
      price: 999,
      imageColor: Color(0xFFEAF2FF),
      description: 'Colorful meenakari bangle pair with traditional finish.',
      details: 'Material: Metal\nSet: Pair\nFit: Standard',
      stockLeft: 10,
    ),
    HomeProduct(
      id: 'mock-20',
      name: 'Temple Pendant Necklace',
      shopName: 'Zari & Pearl Studio',
      category: AppCategories.artificialJewelry,
      categoryName: AppCategories.artificialJewelry,
      price: 1599,
      imageColor: Color(0xFFE4EDFF),
      description: 'Temple-inspired pendant necklace with antique look.',
      details: 'Material: Alloy\nLength: Adjustable\nFinish: Antique gold',
      stockLeft: 5,
    ),
  ];
}
