import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/browse/browse_store.dart';
import '../../core/auth/sign_in_required_dialog.dart';
import '../../core/cart/cart_navigation.dart';
import '../../core/cart/cart_store.dart';
import '../../core/config/app_categories.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/mock/home_mock_data.dart';
import '../../core/recent/recent_view_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/product_grid_skeleton.dart';
import '../../core/widgets/product_size_selector_sheet.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../explore/widgets/recently_viewed_section.dart';
import 'marketplace_service.dart';
import 'product_details_screen.dart';
import 'widgets/home_category_chips.dart';
import 'widgets/home_product_grid.dart';
import 'widgets/home_promo_banner.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_shop_carousel.dart';
import 'widgets/home_sticky_search_header.dart';
import 'widgets/home_top_bar.dart';
import 'widgets/under_budget_section.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _marketplaceService = MarketplaceService();
  final _browse = BrowseStore.instance;

  List<HomeProduct> _products = const [];
  bool _usingLiveData = false;
  bool _loadingProducts = true;
  String? _loadError;
  late String _loadedMarket;
  Timer? _searchDebounce;
  String _loadedBrowseKey = '';

  @override
  void initState() {
    super.initState();
    _loadedMarket = _browse.market;
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _browse.addListener(_onBrowseChanged);
    _loadCatalog();
  }

  String get _browseKey =>
      '${_browse.market}|${_browse.category}|${_browse.query}|'
      '${_browse.filters.minPrice}|${_browse.filters.maxPrice}|'
      '${_browse.filters.inStockOnly}';

  void _onBrowseChanged() {
    if (!mounted) return;
    final marketChanged = _browse.market != _loadedMarket;
    final browseChanged = _browseKey != _loadedBrowseKey;

    if (!marketChanged && !browseChanged) return;

    if (marketChanged) {
      _loadedMarket = _browse.market;
      _loadedBrowseKey = _browseKey;
      setState(() {});
      _loadCatalog();
      return;
    }
    if (browseChanged) {
      _loadedBrowseKey = _browseKey;
      setState(() {});
      _searchDebounce?.cancel();
      _searchDebounce = Timer(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        _loadProducts();
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _browse.removeListener(_onBrowseChanged);
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    _loadMarkets();
    _loadCategories();
    await _loadProducts();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _marketplaceService.fetchCategories();
      if (mounted && categories.isNotEmpty) {
        setState(() {
          AppCategories.setDynamicCategories(categories);
        });
      }
    } catch (_) {}
  }

  Future<void> _loadMarkets() async {
    try {
      final markets = await _marketplaceService.fetchMarkets();
      if (mounted && markets.isNotEmpty) {
        _browse.setMarkets(markets);
      }
    } catch (_) {}
  }

  Future<void> _loadProducts() async {
    final market = _browse.marketShort;
    final browseKey = _browseKey;
    _loadedMarket = _browse.market;
    _loadedBrowseKey = browseKey;
    setState(() => _loadingProducts = true);
    try {
      final products = await _marketplaceService.fetchProducts(
        market: market,
        category: _browse.category,
        query: _browse.query,
        minPrice: _browse.filters.minPrice,
        maxPrice: _browse.filters.maxPrice,
        inStockOnly: _browse.filters.inStockOnly,
      );
      if (!mounted) return;
      if (_browseKey != browseKey) return;
      setState(() {
        _products = products;
        _usingLiveData = true;
        _loadingProducts = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      if (_browseKey != browseKey) return;
      setState(() {
        _products = const [];
        _usingLiveData = false;
        _loadingProducts = false;
        _loadError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  List<HomeProduct> get _filteredProducts {
    var list = List<HomeProduct>.from(_products);
    switch (_browse.filters.sort) {
      case ProductSort.popular:
        break;
      case ProductSort.priceLowHigh:
        list.sort((a, b) => a.price.compareTo(b.price));
      case ProductSort.priceHighLow:
        list.sort((a, b) => b.price.compareTo(a.price));
    }
    return list;
  }

  void _clearBrowse() {
    _browse.clearSearch();
    _browse.clearFilters();
    _browse.setCategory(AppCategories.all);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primaryPurple,
        content: Text(
          message,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  String _sectionSubtitle(BuildContext context) {
    final s = context.s;
    final category = _browse.category;
    final q = _browse.query.trim();
    if (q.isNotEmpty) {
      return s.resultsForQuery(q);
    }
    if (category != AppCategories.all) {
      return s.showingCategoryProducts(category);
    }
    return _usingLiveData
        ? s.freshFindsFrom(_browse.marketShort)
        : (_loadError != null
            ? s.couldNotRefreshPullRetry
            : s.noLiveProductsYet);
  }

  bool get _isBrowsing =>
      _browse.query.trim().isNotEmpty ||
      _browse.category != AppCategories.all ||
      _browse.filters.isActive;

  @override
  Widget build(BuildContext context) {
    final products = _filteredProducts;
    final showDiscovery = !_isBrowsing && !_loadingProducts;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primaryPurple,
        onRefresh: _loadCatalog,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 0,
                      child: HomeTopBar(
                        location: _browse.market,
                        markets: _browse.markets,
                        onMarketSelected: (market) {
                          if (market == _browse.market) return;
                          _browse.setMarket(market);
                          _showSnack(context.s.shoppingInMarket(market));
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: const HomePromoBanner(),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: HomeStickySearchDelegate(
                search: const HomeSearchBar(),
                chips: HomeCategoryChips(
                  categories: AppCategories.currentChips,
                  selected: _browse.category,
                  onSelected: _browse.setCategory,
                ),
              ),
            ),
            if (showDiscovery)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(
                    children: [
                      ListenableBuilder(
                        listenable: RecentViewStore.instance,
                        builder: (context, _) {
                          if (RecentViewStore.instance.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return const Column(
                            children: [
                              RecentlyViewedSection(),
                              SizedBox(height: 20),
                            ],
                          );
                        },
                      ),
                      UnderBudgetSection(
                        products: _products,
                        catalog: _products,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: HomeSectionHeader(
                  title: _browse.query.trim().isNotEmpty
                      ? context.s.searchResults
                      : context.s.popularPicks,
                  subtitle: _sectionSubtitle(context),
                  actionLabel: _browse.hasActiveFilters ? context.s.clear : null,
                  onActionTap:
                      _browse.hasActiveFilters ? _clearBrowse : null,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              sliver: SliverToBoxAdapter(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _loadingProducts
                      ? const ProductGridSkeleton(
                          key: ValueKey('skeleton'),
                        )
                      : products.isEmpty
                          ? _EmptyCategoryState(
                              key: ValueKey(
                                'empty-${_browse.category}-${_browse.query}-$_loadError',
                              ),
                              category: _browse.category,
                              query: _browse.query,
                              loadError: _loadError,
                              onClear: _clearBrowse,
                              onRetry: _loadCatalog,
                            )
                          : HomeProductGrid(
                              key: ValueKey(
                                'grid-${_browse.category}-${_browse.query}-${products.length}',
                              ),
                              products: products,
                              onProductTap: (product) {
                                ProductDetailsScreen.open(
                                  context,
                                  product: product,
                                  catalog: _products,
                                );
                              },
                              onAddTap: (product) async {
                                if (!product.canAddToCart) {
                                  _showSnack(
                                    context.s.productOutOfStock(product.name),
                                  );
                                  return;
                                }
                                if (!await ensureSignedIn(context)) return;

                                String? chosenSize;
                                if (product.hasSizes) {
                                  chosenSize = await ProductSizeSelectorSheet.show(
                                    context,
                                    product: product,
                                  );
                                  if (chosenSize == null) return;
                                }

                                final targetProduct = chosenSize != null
                                    ? product.copyWith(selectedSize: chosenSize)
                                    : product;
                                await CartStore.instance.add(targetProduct);
                                if (!context.mounted) return;
                                await CartNavigation.openAfterAdd(context);
                              },
                            ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCategoryState extends StatelessWidget {
  const _EmptyCategoryState({
    super.key,
    required this.category,
    this.query = '',
    this.loadError,
    this.onClear,
    this.onRetry,
  });

  final String category;
  final String query;
  final String? loadError;
  final VoidCallback? onClear;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final hasQuery = query.trim().isNotEmpty;
    final hasError = loadError != null && loadError!.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 8),
      child: Column(
        children: [
          Icon(
            hasError
                ? Icons.wifi_off_rounded
                : hasQuery
                    ? Icons.search_off_rounded
                    : Icons.inventory_2_outlined,
            size: 40,
            color: AppColors.primaryPurple.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 12),
          Text(
            hasError
                ? context.s.couldNotLoadProducts
                : hasQuery
                    ? context.s.noResultsForQuery(query.trim())
                    : context.s.noProductsInCategoryYet(category),
            textAlign: TextAlign.center,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textDark,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasError
                ? context.s.checkConnectionTryAgain
                : hasQuery
                    ? context.s.tryAnotherKeywordOrClear
                    : context.s.productsOfflineUntilPlanActive,
            textAlign: TextAlign.center,
            style: AppTheme.body(size: 12),
          ),
          if (hasError && onRetry != null) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => onRetry?.call(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryPurple,
                backgroundColor: AppColors.lavender,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: Text(
                context.s.retry,
                style: AppTheme.body(
                  size: 13,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ] else if (onClear != null && hasQuery) ...[
            const SizedBox(height: 16),
            TextButton(
              onPressed: onClear,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryPurple,
                backgroundColor: AppColors.lavender,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: Text(
                context.s.clearFilters,
                style: AppTheme.body(
                  size: 13,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
