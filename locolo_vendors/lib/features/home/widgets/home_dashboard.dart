import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../home_service.dart';
import '../models/catalog_compliance.dart';
import 'add_category_sheet.dart';
import 'catalog_limit_exceeded_dialog.dart';
import 'home_product_grid.dart';
import 'home_stats_row.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => HomeDashboardState();
}

class HomeDashboardState extends State<HomeDashboard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _homeService = HomeService();

  String _selectedCategory = 'All Products';
  List<String> _categories = const ['All Products'];
  final Map<String, String> _categoryIdsByName = {};
  List<ProductItem> _products = const [];
  String _shopName = '';
  String _shopTagline = '';
  int _totalOrders = 0;
  num _monthlySales = 0;
  String _planLabel = 'Standard';
  int? _maxCategories;
  CatalogCompliance _catalogCompliance = const CatalogCompliance();

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _loadHome();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> reload() => _loadHome();

  Future<void> _loadHome() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _homeService.fetchHome();
      if (!mounted) return;

      final shop = data['shop'] as Map<String, dynamic>? ?? {};
      final stats = data['stats'] as Map<String, dynamic>? ?? {};
      final categoryRows = (data['categories'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final categories = categoryRows
          .map((item) => item['name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toList();
      final products = (data['products'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => ProductItem.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      final catalogLimits = data['catalogLimits'] as Map<String, dynamic>? ?? {};
      final complianceRaw = data['catalogCompliance'] as Map<String, dynamic>?;

      setState(() {
        _shopName = shop['shopName']?.toString() ?? '';
        _shopTagline = shop['shopTagline']?.toString() ?? '';
        _totalOrders = (stats['totalOrders'] as num?)?.toInt() ?? 0;
        _monthlySales = stats['monthlySales'] as num? ?? 0;
        _planLabel = catalogLimits['planLabel']?.toString() ?? 'Standard';
        _maxCategories = (catalogLimits['maxCategories'] as num?)?.toInt();
        _catalogCompliance = CatalogCompliance.fromJson(complianceRaw);
        _categoryIdsByName
          ..clear()
          ..addEntries(
            categoryRows
                .where(
                  (row) =>
                      (row['id']?.toString() ?? '').isNotEmpty &&
                      (row['name']?.toString() ?? '').isNotEmpty,
                )
                .map(
                  (row) => MapEntry(
                    row['name']!.toString(),
                    row['id']!.toString(),
                  ),
                ),
          );
        _categories = ['All Products', ...categories];
        _products = products;
        if (!_categories.contains(_selectedCategory)) {
          _selectedCategory = 'All Products';
        }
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
        _error = context.s.failedLoadHome;
      });
    }
  }

  Future<void> _openAddCategorySheet() async {
    if (!_catalogCompliance.isCompliant) {
      await showCatalogLimitExceededDialog(
        context,
        compliance: _catalogCompliance,
      );
      return;
    }

    final name = await showAddCategorySheet(
      context,
      existingCategories: _categories,
      maxCategories: _maxCategories,
      currentCategoryCount:
          _categories.where((item) => item != 'All Products').length,
      planLabel: _planLabel,
    );
    if (!mounted || name == null || name.isEmpty) return;

    try {
      final category = await _homeService.createCategory(name);
      final createdName = category['name']?.toString() ?? name;
      if (!mounted) return;

      setState(() {
        if (!_categories.contains(createdName)) {
          _categories = [..._categories, createdName];
        }
        final createdId = category['id']?.toString();
        if (createdId != null && createdId.isNotEmpty) {
          _categoryIdsByName[createdName] = createdId;
        }
        _selectedCategory = createdName;
      });

      _showMessage(context.s.categoryAdded(createdName));
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    }
  }

  Future<void> _confirmDeleteCategory(String categoryName) async {
    if (categoryName == 'All Products') return;
    final categoryId = _categoryIdsByName[categoryName];
    if (categoryId == null || categoryId.isEmpty) {
      _showMessage(context.s.unableDeleteCategoryRefresh);
      return;
    }

    final productCount =
        _products.where((p) => p.category == categoryName).length;
    final s = context.s;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          s.deleteCategoryTitle,
          style: AppTheme.headingSerif(size: 20),
        ),
        content: Text(
          productCount > 0
              ? s.deleteCategoryWithProducts(categoryName, productCount)
              : s.deleteCategoryConfirm(categoryName),
          style: AppTheme.body(size: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.cancel, style: AppTheme.body(size: 14)),
          ),
          if (productCount == 0)
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFE53935),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Text(s.delete),
            ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _homeService.deleteCategory(categoryId);
      if (!mounted) return;
      setState(() {
        _categories = _categories.where((c) => c != categoryName).toList();
        _categoryIdsByName.remove(categoryName);
        if (_selectedCategory == categoryName) {
          _selectedCategory = 'All Products';
        }
      });
      _showMessage(context.s.categoryDeleted(categoryName));
      await _loadHome();
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context.s.couldNotDeleteCategory);
    }
  }

  void _showMessage(String message) {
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
    final s = context.s;
    return SafeArea(
      top: false,
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primaryPurple,
        onRefresh: _loadHome,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryPurple,
                  ),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: AppTheme.body(size: 14),
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: _loadHome,
                        child: Text(
                          s.retry,
                          style: AppTheme.body(
                            size: 14,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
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
                        child: const _HomeTopBar(),
                      ),
                      const SizedBox(height: 16),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 1,
                        child: _ShopInfoSection(
                          shopName: _shopName.isEmpty ? s.yourShop : _shopName,
                          shopTagline: _shopTagline.isEmpty
                              ? s.shopTagline
                              : _shopTagline,
                        ),
                      ),
                      const SizedBox(height: 14),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 2,
                        child: HomeStatsRow(
                          totalOrders: _totalOrders,
                          monthlySales: _monthlySales,
                        ),
                      ),
                      const SizedBox(height: 16),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 3,
                        child: _CategoryChips(
                          categories: _categories,
                          selected: _selectedCategory,
                          onSelected: (cat) {
                            setState(() => _selectedCategory = cat);
                          },
                          onAddPressed: _openAddCategorySheet,
                          onDeleteRequested: _confirmDeleteCategory,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverToBoxAdapter(
                  child: StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: HomeProductGrid(
                      category: _selectedCategory,
                      products: _products,
                    ),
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

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar();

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
          Text(
            context.s.laneCartVendors,
            style: AppTheme.headingSerif(
              size: 18,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopInfoSection extends StatelessWidget {
  const _ShopInfoSection({
    required this.shopName,
    required this.shopTagline,
  });

  final String shopName;
  final String shopTagline;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            shopName,
            style: AppTheme.headingSerif(
              size: 24,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            shopTagline,
            style: AppTheme.body(size: 13, color: AppColors.textGray, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selected,
    required this.onSelected,
    required this.onAddPressed,
    required this.onDeleteRequested,
  });

  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelected;
  final VoidCallback onAddPressed;
  final ValueChanged<String> onDeleteRequested;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == categories.length) {
            return Material(
              color: AppColors.oliveBrown,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                onTap: onAddPressed,
                borderRadius: BorderRadius.circular(10),
                child: const SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(Icons.add_rounded, color: AppColors.white, size: 22),
                ),
              ),
            );
          }

          final category = categories[index];
          final isSelected = category == selected;
          final canDelete = category != 'All Products';

          return AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: Material(
              color: isSelected ? AppColors.primaryPurple : AppColors.white,
              borderRadius: BorderRadius.circular(20),
              elevation: isSelected ? 2 : 0,
              shadowColor: AppColors.primaryPurple.withValues(alpha: 0.2),
              child: InkWell(
                onTap: () => onSelected(category),
                onLongPress:
                    canDelete ? () => onDeleteRequested(category) : null,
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
                    category == 'All Products'
                        ? s.allProducts
                        : s.catalogOptionLabel(category),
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
