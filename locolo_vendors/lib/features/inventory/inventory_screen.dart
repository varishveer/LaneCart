import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_product_card.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../home/home_service.dart';
import '../home/models/catalog_compliance.dart';
import 'inventory_service.dart';
import 'models/inventory_product.dart';
import 'widgets/inventory_product_details_sheet.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => InventoryScreenState();
}

class InventoryScreenState extends State<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _searchController = TextEditingController();
  final _inventoryService = InventoryService();
  final _homeService = HomeService();
  String _selectedStockFilter = 'All Items';
  String _selectedCategoryFilter = 'All Categories';
  List<InventoryProduct> _products = [];
  String _shopName = 'Your Shop';
  String _planLabel = 'Standard';
  int? _maxProductsTotal;
  int? _maxProductsPerCategory;
  bool _loading = true;
  String? _error;
  bool _accountActivityDisabled = false;
  CatalogCompliance _catalogCompliance = const CatalogCompliance();

  static String _accountDisabledMessage(AppStrings s) => s.accountActivityDisabled;

  static const _stockFilterKeys = ['All Items', 'In Stock', 'Out of Stock'];

  List<String> _stockFilters(AppStrings s) => [
        s.allItems,
        '${s.inStock} (${_products.where((p) => p.inStock).length})',
        '${s.outOfStock} (${_products.where((p) => !p.inStock).length})',
      ];

  String _selectedStockFilterLabel(AppStrings s) {
    final inStockCount = _products.where((p) => p.inStock).length;
    final outCount = _products.where((p) => !p.inStock).length;
    return switch (_selectedStockFilter) {
      'In Stock' => '${s.inStock} ($inStockCount)',
      'Out of Stock' => '${s.outOfStock} ($outCount)',
      _ => s.allItems,
    };
  }

  List<String> _categoryFilters(AppStrings s) {
    final categories = _products.map((p) => p.category).toSet().toList()..sort();
    return [
      s.allCategories,
      ...categories.map((category) {
        final count = _products.where((p) => p.category == category).length;
        return '${s.catalogOptionLabel(category)} ($count)';
      }),
    ];
  }

  String _selectedCategoryFilterLabel(AppStrings s) {
    if (_selectedCategoryFilter == 'All Categories') {
      return s.allCategories;
    }
    final count =
        _products.where((p) => p.category == _selectedCategoryFilter).length;
    return '${s.catalogOptionLabel(_selectedCategoryFilter)} ($count)';
  }

  List<InventoryProduct> get _filteredProducts {
    var list = _products;

    if (_selectedStockFilter == 'In Stock') {
      list = list.where((p) => p.inStock).toList();
    } else if (_selectedStockFilter == 'Out of Stock') {
      list = list.where((p) => !p.inStock).toList();
    }

    if (_selectedCategoryFilter != 'All Categories') {
      list = list.where((p) => p.category == _selectedCategoryFilter).toList();
    }

    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list
          .where((p) => p.name.toLowerCase().contains(query))
          .toList();
    }

    return list;
  }

  void addProduct(InventoryProduct product) {
    setState(() => _products.insert(0, product));
  }

  void replaceProduct(InventoryProduct product) {
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index < 0) {
      setState(() => _products.insert(0, product));
      return;
    }
    setState(() => _products[index] = product);
  }

  Future<void> _openProductDetails(InventoryProduct product) async {
    final updated = await showInventoryProductDetailsSheet(context, product);
    if (!mounted || updated == null) return;
    replaceProduct(updated);
  }

  void setAccountActivityDisabled(bool disabled) {
    if (_accountActivityDisabled == disabled) return;
    setState(() => _accountActivityDisabled = disabled);
  }

  void setCatalogCompliance(CatalogCompliance compliance) {
    if (_catalogCompliance.isCompliant == compliance.isCompliant &&
        _catalogCompliance.message == compliance.message) {
      return;
    }
    setState(() => _catalogCompliance = compliance);
  }

  String? get addProductBlockedReason {
    if (_accountActivityDisabled) {
      return _accountDisabledMessage(
        AppStrings(LocaleController.instance.language),
      );
    }
    final s = AppStrings(LocaleController.instance.language);
    if (!_catalogCompliance.isCompliant) {
      return _catalogCompliance.message ??
          s.catalogExceedsPlanRemoveFirst(
            s.localizedPlanLabel(_catalogCompliance.planLabel),
          );
    }
    if (_maxProductsTotal != null && _products.length >= _maxProductsTotal!) {
      return s.planAllowsOnlyTotal(
        s.localizedPlanLabel(_planLabel),
        _maxProductsTotal!,
      );
    }
    return null;
  }

  Future<void> reload() => _loadInventory();

  Future<void> _loadInventory() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _inventoryService.fetchInventory(),
        _homeService.fetchHome(),
      ]);
      if (!mounted) return;
      final products = results[0] as List<InventoryProduct>;
      final homeData = results[1] as Map<String, dynamic>;
      final shop = homeData['shop'] as Map<String, dynamic>? ?? {};
      final catalogLimits =
          homeData['catalogLimits'] as Map<String, dynamic>? ?? {};
      final complianceRaw =
          homeData['catalogCompliance'] as Map<String, dynamic>?;
      final billingRaw = homeData['billing'] as Map<String, dynamic>? ?? {};
      setState(() {
        _products = products;
        _shopName = shop['shopName']?.toString() ??
            AppStrings(LocaleController.instance.language).yourShop;
        _planLabel = catalogLimits['planLabel']?.toString() ?? 'Standard';
        _maxProductsTotal =
            (catalogLimits['maxProductsTotal'] as num?)?.toInt();
        _maxProductsPerCategory =
            (catalogLimits['maxProductsPerCategory'] as num?)?.toInt();
        _catalogCompliance = CatalogCompliance.fromJson(complianceRaw);
        _accountActivityDisabled =
            billingRaw['billingMode']?.toString() == 'subscription' &&
            billingRaw['subscriptionActive'] != true;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = AppStrings(LocaleController.instance.language).failedLoadInventory;
      });
    }
  }

  Future<void> _setStock(InventoryProduct product, bool inStock) async {
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index < 0) return;

    setState(() {
      _products[index] = product.copyWith(inStock: inStock);
    });

    try {
      final updated = await _inventoryService.updateStock(
        productId: product.id,
        inStock: inStock,
      );
      if (!mounted) return;
      setState(() {
        final i = _products.indexWhere((item) => item.id == product.id);
        if (i >= 0) _products[i] = updated;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        final i = _products.indexWhere((item) => item.id == product.id);
        if (i >= 0) _products[i] = product;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.primaryPurple,
        ),
      );
    }
  }

  Future<void> _deleteProduct(InventoryProduct product) async {
    final index = _products.indexWhere((item) => item.id == product.id);
    if (index < 0) return;
    final removed = _products[index];
    setState(() => _products.removeAt(index));

    try {
      await _inventoryService.deleteProduct(product.id);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _products.insert(index, removed));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.primaryPurple,
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _searchController.addListener(() => setState(() {}));
    _loadInventory();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final products = _filteredProducts;
    final stockFilters = _stockFilters(s);
    final categoryFilters = _categoryFilters(s);

    return SafeArea(
      top: false,
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primaryPurple,
        onRefresh: _loadInventory,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primaryPurple),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: _loadInventory,
                          child: Text(s.retry),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else ...[
            SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 0,
                    child: _InventoryHeader(shopName: _shopName),
                  ),
                  if (!_catalogCompliance.isCompliant) ...[
                    const SizedBox(height: 12),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: _ComplianceWarningCard(
                        message: _catalogCompliance.message ??
                            s.catalogExceedsPlan(
                              s.localizedPlanLabel(
                                _catalogCompliance.planLabel,
                              ),
                            ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: _SearchBar(controller: _searchController),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 2,
                    child: _TotalInventoryCard(
                      s: s,
                      itemCount: _products.length,
                      planLabel: _planLabel,
                      maxProductsTotal: _maxProductsTotal,
                      maxProductsPerCategory: _maxProductsPerCategory,
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: _FilterChips(
                      filters: stockFilters,
                      selected: _selectedStockFilterLabel(s),
                      onSelected: (f) => setState(() {
                        final index = stockFilters.indexOf(f);
                        if (index >= 0) {
                          _selectedStockFilter = _stockFilterKeys[index];
                        }
                      }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: _FilterChips(
                      filters: categoryFilters,
                      selected: _selectedCategoryFilterLabel(s),
                      onSelected: (f) => setState(() {
                        if (f == s.allCategories) {
                          _selectedCategoryFilter = 'All Categories';
                          return;
                        }
                        final labelPart = f.split(' (').first;
                        final categories =
                            _products.map((p) => p.category).toSet();
                        _selectedCategoryFilter = categories.firstWhere(
                          (c) => s.catalogOptionLabel(c) == labelPart,
                          orElse: () => labelPart,
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
            sliver: products.isEmpty
                ? SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text(
                          s.noProductsFound,
                          style: AppTheme.body(size: 14, color: AppColors.textGray),
                        ),
                      ),
                    ),
                  )
                : SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.48,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final product = products[index];
                        return StaggeredEntrance(
                          controller: _entranceController,
                          index: 5 + (index % 4),
                          child: PremiumProductCard(
                            name: product.name,
                            price: product.price,
                            category: product.category,
                            imageColor: product.imageColor,
                            imageUrl: product.imageUrl,
                            subtitle: product.details,
                            outOfStock: product.outOfStock,
                            statusLabel: product.inStock ? s.live : null,
                            onTap: () => _openProductDetails(product),
                            footer: _InventoryCardFooter(
                              product: product,
                              onStockChanged: (inStock) {
                                _setStock(product, inStock);
                              },
                              onDelete: () {
                                _deleteProduct(product);
                              },
                            ),
                          ),
                        );
                      },
                      childCount: products.length,
                    ),
                  ),
          ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InventoryHeader extends StatelessWidget {
  const _InventoryHeader({required this.shopName});

  final String shopName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryPurple, AppColors.neonPurple],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              size: 17,
              color: AppColors.yellow,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              shopName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.headingSerif(
                size: 18,
                color: AppColors.primaryPurple,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      scrollPadding: AppTheme.keyboardScrollPadding,
      style: AppTheme.body(size: 14, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: context.s.searchProductsHint,
        hintStyle: AppTheme.body(
          size: 14,
          color: AppColors.textGray.withValues(alpha: 0.55),
        ),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textGray, size: 22),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryPurple, width: 1.4),
        ),
      ),
    );
  }
}

class _TotalInventoryCard extends StatelessWidget {
  const _TotalInventoryCard({
    required this.s,
    required this.itemCount,
    required this.planLabel,
    required this.maxProductsTotal,
    required this.maxProductsPerCategory,
  });

  final AppStrings s;
  final int itemCount;
  final String planLabel;
  final int? maxProductsTotal;
  final int? maxProductsPerCategory;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryPurple, AppColors.neonPurple],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: AppColors.yellow,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.totalInventory,
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.inventoryItems(itemCount),
                  style: AppTheme.body(
                    size: 22,
                    color: AppColors.white,
                    weight: FontWeight.w700,
                  ),
                ),
                if (maxProductsTotal != null || maxProductsPerCategory != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    maxProductsTotal != null
                        ? s.planTotalProductsLine(
                            s.localizedPlanLabel(planLabel),
                            itemCount,
                            maxProductsTotal!,
                          )
                        : s.planMaxPerCategoryLine(
                            s.localizedPlanLabel(planLabel),
                            maxProductsPerCategory!,
                          ),
                    style: AppTheme.body(
                      size: 10.5,
                      color: AppColors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  final List<String> filters;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = filter == selected;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: Material(
              color: isSelected ? AppColors.primaryPurple : AppColors.white,
              borderRadius: BorderRadius.circular(20),
              elevation: isSelected ? 2 : 0,
              shadowColor: AppColors.primaryPurple.withValues(alpha: 0.2),
              child: InkWell(
                onTap: () => onSelected(filter),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primaryPurple
                          : AppColors.borderGray,
                    ),
                  ),
                  child: Text(
                    filter,
                    style: AppTheme.body(
                      size: 12,
                      color: isSelected ? AppColors.white : AppColors.textDark,
                      weight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InventoryCardFooter extends StatelessWidget {
  const _InventoryCardFooter({
    required this.product,
    required this.onStockChanged,
    required this.onDelete,
  });

  final InventoryProduct product;
  final ValueChanged<bool> onStockChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                product.inStock
                    ? (product.stockLeft != null
                        ? s.stockLeft(product.stockLeft!)
                        : s.inStock)
                    : s.restockNeeded,
                style: AppTheme.body(
                  size: 10,
                  color: product.inStock
                      ? AppColors.textGray
                      : const Color(0xFFE53935),
                  weight: FontWeight.w500,
                ),
              ),
            ),
            Transform.scale(
              scale: 0.7,
              child: Switch(
                value: product.inStock,
                onChanged: onStockChanged,
                activeThumbColor: AppColors.white,
                activeTrackColor: AppColors.primaryPurple,
                inactiveThumbColor: AppColors.white,
                inactiveTrackColor: AppColors.borderGray,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: onDelete,
          behavior: HitTestBehavior.opaque,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.delete_outline_rounded,
                size: 14,
                color: Color(0xFFE53935),
              ),
              const SizedBox(width: 4),
              Text(
                s.delete,
                style: AppTheme.body(
                  size: 10.5,
                  color: const Color(0xFFE53935),
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ComplianceWarningCard extends StatelessWidget {
  const _ComplianceWarningCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.yellow.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.yellow.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.textDark,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: AppTheme.body(
                size: 13,
                color: AppColors.textDark.withValues(alpha: 0.82),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
