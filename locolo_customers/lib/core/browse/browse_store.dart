import 'package:flutter/foundation.dart';

import '../brand/app_brand.dart';
import '../config/app_categories.dart';
import '../mock/home_mock_data.dart';

enum ProductSort {
  popular,
  priceLowHigh,
  priceHighLow,
}

class ProductFilters {
  const ProductFilters({
    this.minPrice = 0,
    this.maxPrice = 10000,
    this.inStockOnly = false,
    this.sort = ProductSort.popular,
  });

  final double minPrice;
  final double maxPrice;
  final bool inStockOnly;
  final ProductSort sort;

  static const defaults = ProductFilters();

  bool get isActive =>
      minPrice > 0 ||
      maxPrice < 10000 ||
      inStockOnly ||
      sort != ProductSort.popular;

  ProductFilters copyWith({
    double? minPrice,
    double? maxPrice,
    bool? inStockOnly,
    ProductSort? sort,
  }) {
    return ProductFilters(
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      sort: sort ?? this.sort,
    );
  }
}

/// Shared Home ↔ Explore browse state (market, category, search, filters).
class BrowseStore extends ChangeNotifier {
  BrowseStore._();

  static final BrowseStore instance = BrowseStore._();

  String _market = AppBrand.market;
  List<String> _markets = AppBrand.markets;
  String _category = AppCategories.all;
  String _query = '';
  ProductFilters _filters = ProductFilters.defaults;

  String get market => _market;
  List<String> get markets => _markets;
  String get marketShort => _market.split(',').first.trim();
  String get category => _category;
  String get query => _query;
  ProductFilters get filters => _filters;
  bool get hasActiveFilters => _filters.isActive || _query.trim().isNotEmpty;

  void setMarkets(List<String> markets) {
    final combined = <String>{
      ...markets,
      ...AppBrand.markets,
    }.where((e) => e.trim().isNotEmpty).toList();

    if (listEquals(_markets, combined)) return;
    _markets = combined;
    notifyListeners();
  }

  /// Explore uses null when “no category picked yet”; Home uses All.
  String? get exploreCategory =>
      _category == AppCategories.all ? null : _category;

  void setMarket(String market) {
    final next = market.trim();
    if (next.isEmpty || _market == next) return;
    _market = next;
    notifyListeners();
  }

  void setCategory(String category) {
    if (_category == category) return;
    _category = category;
    notifyListeners();
  }

  void setExploreCategory(String? category) {
    setCategory(category ?? AppCategories.all);
  }

  void setQuery(String query) {
    if (_query == query) return;
    _query = query;
    notifyListeners();
  }

  void setFilters(ProductFilters filters) {
    _filters = filters;
    notifyListeners();
  }

  void clearFilters() {
    _filters = ProductFilters.defaults;
    notifyListeners();
  }

  void clearSearch() {
    if (_query.isEmpty) return;
    _query = '';
    notifyListeners();
  }

  List<HomeProduct> apply(List<HomeProduct> source) {
    var list = List<HomeProduct>.from(source);

    if (_category != AppCategories.all) {
      list = list.where((p) => p.category == _category).toList();
    }

    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((p) {
        return p.name.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q) ||
            p.description.toLowerCase().contains(q) ||
            p.displayCategory.toLowerCase().contains(q);
      }).toList();
    }

    list = list.where((p) {
      if (_filters.inStockOnly && !p.isPurchasable) return false;
      if (p.price < _filters.minPrice) return false;
      if (p.price > _filters.maxPrice) return false;
      return true;
    }).toList();

    switch (_filters.sort) {
      case ProductSort.popular:
        break;
      case ProductSort.priceLowHigh:
        list.sort((a, b) => a.price.compareTo(b.price));
      case ProductSort.priceHighLow:
        list.sort((a, b) => b.price.compareTo(a.price));
    }

    return list;
  }
}
