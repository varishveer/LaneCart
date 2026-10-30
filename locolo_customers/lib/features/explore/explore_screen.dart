import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/auth/sign_in_required_dialog.dart';
import '../../core/browse/browse_store.dart';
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
import '../home/marketplace_service.dart';
import '../home/product_details_screen.dart';
import '../home/widgets/home_product_grid.dart';
import '../home/widgets/home_search_bar.dart';
import '../home/widgets/home_shop_carousel.dart';
import '../home/widgets/under_budget_section.dart';
import 'widgets/explore_header.dart';
import 'widgets/explore_masthead.dart';
import 'widgets/explore_sticky_search.dart';
import 'widgets/recently_viewed_section.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => ExploreScreenState();
}

class ExploreScreenState extends State<ExploreScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _marketplaceService = MarketplaceService();
  final _browse = BrowseStore.instance;

  List<HomeProduct> _products = const [];
  List<HomeShop> _shops = const [];
  bool _loadingProducts = true;
  bool _loadingShops = true;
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
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _browse.addListener(_onBrowseChanged);
    _loadCatalog();
  }

  String get _browseKey =>
      '${_browse.market}|${_browse.exploreCategory ?? AppCategories.all}|'
      '${_browse.query}|${_browse.filters.minPrice}|'
      '${_browse.filters.maxPrice}|${_browse.filters.inStockOnly}';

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
    _loadCategories();
    _loadMarkets();
    await Future.wait([_loadProducts(), _loadShops()]);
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

  Future<void> _loadShops() async {
    final market = _browse.marketShort;
    setState(() => _loadingShops = true);
    try {
      final shops = await _marketplaceService.fetchShops(market: market);
      if (!mounted) return;
      if (_browse.marketShort != market) return;
      setState(() {
        _shops = shops;
        _loadingShops = false;
      });
    } catch (_) {
      if (!mounted) return;
      if (_browse.marketShort != market) return;
      setState(() {
        _shops = const [];
        _loadingShops = false;
      });
    }
  }

  Future<void> _loadProducts() async {
    final market = _browse.marketShort;
    final browseKey = _browseKey;
    final category = _browse.exploreCategory ?? AppCategories.all;
    _loadedMarket = _browse.market;
    _loadedBrowseKey = browseKey;
    setState(() => _loadingProducts = true);
    try {
      final products = await _marketplaceService.fetchProducts(
        market: market,
        category: category,
        query: _browse.query,
        minPrice: _browse.filters.minPrice,
        maxPrice: _browse.filters.maxPrice,
        inStockOnly: _browse.filters.inStockOnly,
      );
      if (!mounted) return;
      if (_browseKey != browseKey) return;
      setState(() {
        _products = products;
        _loadingProducts = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      if (_browseKey != browseKey) return;
      setState(() {
        _products = const [];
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

  bool get _isBrowsing =>
      _browse.query.trim().isNotEmpty ||
      _browse.category != AppCategories.all ||
      _browse.filters.isActive;

  void _clearBrowse() {
    _browse.clearSearch();
    _browse.clearFilters();
    _browse.setCategory(AppCategories.all);
  }

  String _resultsTitle(BuildContext context) {
    final q = _browse.query.trim();
    if (q.isNotEmpty) return context.s.searchResults;
    if (_browse.category != AppCategories.all) return _browse.category;
    return context.s.fromTheLanes;
  }

  String _resultsSubtitle(BuildContext context) {
    final s = context.s;
    final q = _browse.query.trim();
    if (_loadingProducts) return s.loadingProducts;
    if (_loadError != null) return s.couldNotLoadProductsPullRetry;
    if (q.isNotEmpty) return s.resultsForQuery(q);
    if (_browse.category != AppCategories.all) {
      return s.piecesToBrowse(_filteredProducts.length);
    }
    return s.picksNearYou(_filteredProducts.length);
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

  @override
  Widget build(BuildContext context) {
    final products = _filteredProducts;
    final selectedCategory = _browse.exploreCategory;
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
              child: StaggeredEntrance(
                controller: _entranceController,
                index: 0,
                child: ExploreMasthead(
                  location: _browse.market,
                  markets: AppBrand.markets,
                  onMarketSelected: (market) {
                    if (market == _browse.market) return;
                    _browse.setMarket(market);
                    _showSnack(context.s.shoppingInMarket(market));
                  },
                ),
              ),
            ),
            CollapsingStickySearch(
              search: HomeSearchBar(
                hint: context.s.exploreSearchHint,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: HomeSectionHeader(
                        title: context.s.browseByLane,
                        subtitle: selectedCategory == null
                            ? context.s.pickCategoryToDigIn
                            : context.s.showingCategory(selectedCategory),
                        actionLabel:
                            selectedCategory != null ? context.s.clear : null,
                        onActionTap: selectedCategory != null
                            ? () => _browse.setCategory(AppCategories.all)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 14),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 2,
                      child: ExploreCategoryMosaic(
                        categories: AppCategories.explore,
                        selected: selectedCategory,
                        onSelected: _browse.setExploreCategory,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showDiscovery)
              ConcurrentDiscovery(
                products: _products,
                shops: _shops,
                loadingShops: _loadingShops,
                market: _browse.marketShort,
                onShopTap: (shop) {
                  _browse.setQuery(shop.name);
                  _showSnack(context.s.showingShop(shop.name));
                },
                entrance: _entranceController,
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 3,
                      child: HomeSectionHeader(
                        title: _resultsTitle(context),
                        subtitle: _resultsSubtitle(context),
                        actionLabel: _isBrowsing ? context.s.clear : null,
                        onActionTap: _isBrowsing ? _clearBrowse : null,
                      ),
                    ),
                    const SizedBox(height: 14),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 4,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _loadingProducts
                            ? const ProductGridSkeleton(
                                key: ValueKey('explore-skeleton'),
                              )
                            : products.isEmpty
                                ? _ExploreEmptyState(
                                    key: ValueKey(
                                      'explore-empty-${_browse.category}-${_browse.query}-$_loadError',
                                    ),
                                    category: _browse.category,
                                    query: _browse.query,
                                    loadError: _loadError,
                                    onClear: _clearBrowse,
                                    onRetry: _loadCatalog,
                                  )
                                : HomeProductGrid(
                                    key: ValueKey(
                                      'explore-grid-${_browse.category}-${_browse.query}-${products.length}',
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
                                          context.s
                                              .productOutOfStock(product.name),
                                        );
                                        return;
                                      }
                                      if (!await ensureSignedIn(context)) {
                                        return;
                                      }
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
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CollapsingStickySearch extends StatelessWidget {
  const CollapsingStickySearch({super.key, required this.search});

  final Widget search;

  @override
  Widget build(BuildContext context) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: ExploreStickySearchDelegate(search: search),
    );
  }
}

class ConcurrentDiscovery extends StatelessWidget {
  const ConcurrentDiscovery({
    super.key,
    required this.products,
    required this.shops,
    required this.loadingShops,
    required this.market,
    required this.onShopTap,
    required this.entrance,
  });

  final List<HomeProduct> products;
  final List<HomeShop> shops;
  final bool loadingShops;
  final String market;
  final ValueChanged<HomeShop> onShopTap;
  final AnimationController entrance;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
        child: Column(
          children: [
            ListenableBuilder(
              listenable: RecentViewStore.instance,
              builder: (context, _) {
                if (RecentViewStore.instance.isEmpty) {
                  return const SizedBox.shrink();
                }
                return StaggeredEntrance(
                  controller: entrance,
                  index: 5,
                  child: const Column(
                    children: [
                      RecentlyViewedSection(),
                      SizedBox(height: 20),
                    ],
                  ),
                );
              },
            ),
            StaggeredEntrance(
              controller: entrance,
              index: 6,
              child: UnderBudgetSection(
                products: products,
                catalog: products,
              ),
            ),
            if (!loadingShops && shops.isNotEmpty) ...[
              const SizedBox(height: 20),
              StaggeredEntrance(
                controller: entrance,
                index: 7,
                child: HomeSectionHeader(
                  title: context.s.shopsNearYou,
                  subtitle: context.s.browseByStoreIn(market),
                ),
              ),
              const SizedBox(height: 12),
              StaggeredEntrance(
                controller: entrance,
                index: 8,
                child: HomeShopCarousel(
                  shops: shops,
                  onShopTap: onShopTap,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExploreEmptyState extends StatelessWidget {
  const _ExploreEmptyState({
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.lavender.withValues(alpha: 0.55),
            AppColors.white.withValues(alpha: 0.9),
          ],
        ),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Icon(
            hasError
                ? Icons.wifi_off_rounded
                : hasQuery
                    ? Icons.search_off_rounded
                    : Icons.layers_outlined,
            size: 38,
            color: AppColors.primaryPurple.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            hasError
                ? context.s.couldNotLoadProducts
                : hasQuery
                    ? context.s.noResultsForQuery(query.trim())
                    : category == AppCategories.all
                        ? context.s.nothingInLanesYet
                        : context.s.noCategoryPicksYet,
            textAlign: TextAlign.center,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasError
                ? context.s.checkConnectionTryAgain
                : context.s.tryAnotherLaneSearchOrClear,
            textAlign: TextAlign.center,
            style: AppTheme.body(size: 12.5),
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
