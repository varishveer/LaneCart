import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/auth_storage.dart';
import '../../core/network/api_client.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_back_button.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../home/home_service.dart';
import '../home/models/catalog_compliance.dart';
import '../home/widgets/add_category_sheet.dart';
import '../home/widgets/catalog_limit_exceeded_dialog.dart';
import 'inventory_service.dart';
import 'models/add_product_form_config.dart';
import 'models/inventory_product.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({
    super.key,
    this.existingProduct,
  });

  final InventoryProduct? existingProduct;

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  final _nameController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _priceController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _stockController = TextEditingController();
  final _customSizeController = TextEditingController();
  final _sizeController = TextEditingController();
  final _colorController = TextEditingController();
  final _materialController = TextEditingController();
  final _finishController = TextEditingController();
  final _dimensionsController = TextEditingController();
  final _themeController = TextEditingController();

  bool _hasSizeRequirement = false;
  final List<String> _availableSizes = [];
  final Map<String, int> _sizeQuantities = {};
  static const List<String> _sizePresets = [
    'S', 'M', 'L', 'XL', 'XXL', '3XL', 'Free Size',
    '28', '30', '32', '34', '36',
    '6', '7', '8', '9', '10'
  ];

  final _inventoryService = InventoryService();
  final _homeService = HomeService();
  final _authStorage = AuthStorage();
  final _imagePicker = ImagePicker();

  String _shopCategory = '';
  AddProductFormProfile _formProfile = AddProductFormProfile.apparel;

  String? _selectedCategory;
  String? _selectedApparelType;
  String? _selectedJewelryType;
  String? _selectedJewelryOccasion;
  String? _selectedDecorType;
  String? _selectedDecorMaterial;
  String? _selectedToyType;
  String? _selectedToyAgeGroup;
  String? _selectedToyOccasion;
  bool _inStock = true;
  final List<String> _photoPaths = [];
  final List<String> _existingPhotoUrls = [];
  String? _originalDetails;
  bool _isPickingPhoto = false;
  bool _isSubmitting = false;
  String _planLabel = 'Standard';
  int? _maxProductsTotal;
  int? _maxProductsPerCategory;
  int? _maxCategories;
  int _totalProducts = 0;
  int _totalCategories = 0;
  Map<String, int> _productsByCategory = const {};
  bool _accountActivityDisabled = false;
  CatalogCompliance _catalogCompliance = const CatalogCompliance();

  static const _maxPhotos = 4;

  bool get _isEditing => widget.existingProduct != null;

  int get _totalPhotoCount => _existingPhotoUrls.length + _photoPaths.length;

  List<String> _categories = [];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _prefillExistingProduct();
    _loadShopContext();
  }

  void _prefillExistingProduct() {
    final product = widget.existingProduct;
    if (product == null) return;

    _nameController.text = product.name;
    final listed = product.price;
    _minPriceController.text =
        (product.minPrice ?? (listed * 0.8).round().clamp(1, listed)).toString();
    _priceController.text = listed.toString();
    _maxPriceController.text =
        (product.maxPrice ?? (listed * 1.2).round().clamp(listed, 10000000))
            .toString();
    _descriptionController.text = product.description?.trim() ?? '';
    if (product.stockLeft != null) {
      _stockController.text = product.stockLeft.toString();
    }
    _selectedCategory = product.category;
    _inStock = product.inStock;
    _originalDetails = product.details;
    if (product.availableSizes.isNotEmpty || product.sizeQuantities.isNotEmpty) {
      _hasSizeRequirement = true;
      _availableSizes.clear();
      _availableSizes.addAll(
        product.availableSizes.isNotEmpty
            ? product.availableSizes
            : product.sizeQuantities.keys,
      );
      _sizeQuantities.clear();
      _sizeQuantities.addAll(product.sizeQuantities);
    }
    _existingPhotoUrls
      ..clear()
      ..addAll(product.photoUrls.take(_maxPhotos));
  }

  Future<void> _loadShopContext() async {
    final vendor = await _authStorage.getVendor();
    final shopCategory = vendor?['category']?.toString() ?? '';
    if (!mounted) return;
    setState(() {
      _shopCategory = shopCategory;
      _formProfile = addProductProfileForShop(shopCategory);
    });
    await _loadLimits();
    await _loadCategories();
  }

  Future<void> _loadLimits() async {
    try {
      final data = await _homeService.fetchHome();
      final limits = data['catalogLimits'] as Map<String, dynamic>? ?? {};
      final usage = data['catalogUsage'] as Map<String, dynamic>? ?? {};
      final billingRaw = data['billing'] as Map<String, dynamic>? ?? {};
      final complianceRaw = data['catalogCompliance'] as Map<String, dynamic>?;
      final productsByCategoryRaw =
          usage['productsByCategory'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _planLabel = limits['planLabel']?.toString() ?? 'Standard';
        _maxProductsTotal = (limits['maxProductsTotal'] as num?)?.toInt();
        _maxProductsPerCategory =
            (limits['maxProductsPerCategory'] as num?)?.toInt();
        _maxCategories = (limits['maxCategories'] as num?)?.toInt();
        _totalProducts = (usage['totalProducts'] as num?)?.toInt() ?? 0;
        _totalCategories = (usage['totalCategories'] as num?)?.toInt() ?? 0;
        _productsByCategory = productsByCategoryRaw.map(
          (key, value) => MapEntry(key, (value as num?)?.toInt() ?? 0),
        );
        _catalogCompliance = CatalogCompliance.fromJson(complianceRaw);
        _accountActivityDisabled =
            billingRaw['billingMode']?.toString() == 'subscription' &&
            billingRaw['subscriptionActive'] != true;
      });
    } catch (_) {
      // Keep screen usable and rely on backend validation if needed.
    }
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await _inventoryService.fetchCategories();
      if (!mounted) return;
      setState(() {
        _categories = [...categories]..sort();
        if (_selectedCategory != null &&
            !_categories.contains(_selectedCategory)) {
          _selectedCategory = null;
        }
      });
    } catch (_) {
      // Keep existing local categories so dropdown value/items stay in sync.
      if (!mounted) return;
      setState(() {
        if (_selectedCategory != null &&
            !_categories.contains(_selectedCategory)) {
          _selectedCategory = null;
        }
      });
    }
  }

  Future<void> _openCreateCategory() async {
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
      currentCategoryCount: _totalCategories,
      planLabel: _planLabel,
    );
    if (!mounted || name == null || name.isEmpty) return;

    try {
      final category = await _homeService.createCategory(name);
      final createdName = (category['name']?.toString() ?? name).trim();
      if (!mounted || createdName.isEmpty) return;

      // Optimistic local update first — avoids DropdownButton crash if reload lags/fails.
      setState(() {
        if (!_categories.contains(createdName)) {
          _categories = [..._categories, createdName]..sort();
        }
        _selectedCategory = createdName;
      });

      await _loadLimits();
      await _loadCategories();
      if (!mounted) return;

      setState(() {
        if (!_categories.contains(createdName)) {
          _categories = [..._categories, createdName]..sort();
        }
        _selectedCategory = createdName;
      });
      _showMessage(context.s.categoryCreatedMessage(createdName));
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context.s.couldNotCreateCategory);
    }
  }

  void _onCategoryChanged(String? value) {
    if (value == _CategoryDropdownField._createCategoryValue) {
      _openCreateCategory();
      return;
    }
    setState(() => _selectedCategory = value);
  }

  void _recalculateTotalStock() {
    if (!_hasSizeRequirement || _availableSizes.isEmpty) return;
    int total = 0;
    for (final sz in _availableSizes) {
      total += _sizeQuantities[sz] ?? 0;
    }
    _stockController.text = total.toString();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _nameController.dispose();
    _minPriceController.dispose();
    _priceController.dispose();
    _maxPriceController.dispose();
    _descriptionController.dispose();
    _stockController.dispose();
    _customSizeController.dispose();
    _sizeController.dispose();
    _colorController.dispose();
    _materialController.dispose();
    _finishController.dispose();
    _dimensionsController.dispose();
    _themeController.dispose();
    super.dispose();
  }

  String _buildDetails() {
    return buildProductDetailsLine(
      profile: _formProfile,
      s: context.s,
      apparelType: _selectedApparelType,
      size: _sizeController.text,
      color: _colorController.text,
      jewelryType: _selectedJewelryType,
      jewelryMaterial: _materialController.text,
      jewelryOccasion: _selectedJewelryOccasion,
      jewelryFinish: _finishController.text,
      decorType: _selectedDecorType,
      decorMaterial: _selectedDecorMaterial ?? _materialController.text,
      decorDimensions: _dimensionsController.text,
      decorTheme: _themeController.text,
      toyType: _selectedToyType,
      toyAgeGroup: _selectedToyAgeGroup,
      toyMaterial: _materialController.text,
      toyOccasion: _selectedToyOccasion,
    );
  }

  List<Widget> _buildProfileDetailFields() {
    final s = context.s;
    return switch (_formProfile) {
      AddProductFormProfile.apparel => [
        _FormLabel(s.productTypeLabel),
        _DropdownField(
          value: _selectedApparelType,
          hint: s.selectTypeHint,
          items: apparelTypes,
          onChanged: (value) => setState(() => _selectedApparelType = value),
        ),
        const SizedBox(height: 12),
        _FormLabel(s.sizeVariantLabel),
        _TextField(
          controller: _sizeController,
          hint: s.sizeVariantExampleHint,
        ),
        const SizedBox(height: 12),
        _FormLabel(s.colorLabel),
        _TextField(
          controller: _colorController,
          hint: s.colorExampleHint,
        ),
      ],
      AddProductFormProfile.jewelry => [
        _FormLabel(s.jewelryTypeLabel),
        _DropdownField(
          value: _selectedJewelryType,
          hint: s.selectJewelryTypeHint,
          items: jewelryTypes,
          onChanged: (value) => setState(() => _selectedJewelryType = value),
        ),
        const SizedBox(height: 12),
        _FormLabel(s.materialLabel),
        _TextField(
          controller: _materialController,
          hint: s.jewelryMaterialExampleHint,
        ),
        const SizedBox(height: 12),
        _FormLabel(s.occasionLabel),
        _DropdownField(
          value: _selectedJewelryOccasion,
          hint: s.selectOccasionHint,
          items: jewelryOccasions,
          onChanged: (value) => setState(() => _selectedJewelryOccasion = value),
        ),
        const SizedBox(height: 12),
        _FormLabel(s.colorFinishLabel),
        _TextField(
          controller: _finishController,
          hint: s.colorFinishExampleHint,
        ),
      ],
      AddProductFormProfile.decorative => [
        _FormLabel(s.itemTypeLabel),
        _DropdownField(
          value: _selectedDecorType,
          hint: s.selectItemTypeHint,
          items: decorItemTypes,
          onChanged: (value) => setState(() => _selectedDecorType = value),
        ),
        const SizedBox(height: 12),
        _FormLabel(s.materialLabel),
        _DropdownField(
          value: _selectedDecorMaterial,
          hint: s.selectMaterialHint,
          items: decorMaterials,
          onChanged: (value) => setState(() => _selectedDecorMaterial = value),
        ),
        const SizedBox(height: 12),
        _FormLabel(s.dimensionsLabel),
        _TextField(
          controller: _dimensionsController,
          hint: s.decorDimensionsExampleHint,
        ),
        const SizedBox(height: 12),
        _FormLabel(s.colorThemeLabel),
        _TextField(
          controller: _themeController,
          hint: s.colorThemeExampleHint,
        ),
      ],
      AddProductFormProfile.toysGifts => [
        _FormLabel(s.productTypeLabel),
        _DropdownField(
          value: _selectedToyType,
          hint: s.selectProductTypeHint,
          items: toyGiftTypes,
          onChanged: (value) => setState(() => _selectedToyType = value),
        ),
        const SizedBox(height: 12),
        _FormLabel(s.ageGroupLabel),
        _DropdownField(
          value: _selectedToyAgeGroup,
          hint: s.selectAgeGroupHint,
          items: toyAgeGroups,
          onChanged: (value) => setState(() => _selectedToyAgeGroup = value),
        ),
        const SizedBox(height: 12),
        _FormLabel(s.materialLabel),
        _TextField(
          controller: _materialController,
          hint: s.toyMaterialExampleHint,
        ),
        const SizedBox(height: 12),
        _FormLabel(s.occasionLabel),
        _DropdownField(
          value: _selectedToyOccasion,
          hint: s.selectOccasionHint,
          items: toyOccasions,
          onChanged: (value) => setState(() => _selectedToyOccasion = value),
        ),
      ],
    };
  }

  Future<void> _onSubmit() async {
    if (_accountActivityDisabled) {
      _showMessage(context.s.accountActivityDisabled);
      return;
    }

    if (!_isEditing && !_catalogCompliance.isCompliant) {
      await showCatalogLimitExceededDialog(
        context,
        compliance: _catalogCompliance,
      );
      return;
    }

    final name = _nameController.text.trim();
    final minPriceText = _minPriceController.text.trim();
    final priceText = _priceController.text.trim();
    final maxPriceText = _maxPriceController.text.trim();

    if (name.isEmpty) {
      _showMessage(context.s.enterProductName);
      return;
    }
    if (_selectedCategory == null) {
      _showMessage(context.s.selectCategory);
      return;
    }
    if (minPriceText.isEmpty || priceText.isEmpty || maxPriceText.isEmpty) {
      _showMessage(context.s.enterAllPrices);
      return;
    }

    final minPrice = int.tryParse(minPriceText);
    final price = int.tryParse(priceText);
    final maxPrice = int.tryParse(maxPriceText);
    if (minPrice == null || minPrice <= 0) {
      _showMessage(context.s.invalidMinPrice);
      return;
    }
    if (price == null || price <= 0) {
      _showMessage(context.s.invalidAvgPrice);
      return;
    }
    if (maxPrice == null || maxPrice <= 0) {
      _showMessage(context.s.invalidMaxPrice);
      return;
    }
    if (minPrice > price) {
      _showMessage(context.s.minGreaterAvg);
      return;
    }
    if (maxPrice < price) {
      _showMessage(context.s.maxLessAvg);
      return;
    }
    if (!_isEditing &&
        _maxProductsTotal != null &&
        _totalProducts >= _maxProductsTotal!) {
      _showMessage(
        context.s.planAllowsTotalProducts(
          context.s.localizedPlanLabel(_planLabel),
          _maxProductsTotal!,
        ),
      );
      return;
    }
    if (!_isEditing &&
        _selectedCategory != null &&
        _maxProductsPerCategory != null &&
        (_productsByCategory[_selectedCategory!] ?? 0) >=
            _maxProductsPerCategory!) {
      _showMessage(
        context.s.planAllowsCategoryProducts(
          context.s.localizedPlanLabel(_planLabel),
          _maxProductsPerCategory!,
        ),
      );
      return;
    }

    if (_totalPhotoCount > _maxPhotos) {
      _showMessage(context.s.maxPhotosUploadMessage(_maxPhotos));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      int? stock = int.tryParse(_stockController.text.trim());
      if (_hasSizeRequirement && _availableSizes.isNotEmpty) {
        int calculatedStock = 0;
        for (final sz in _availableSizes) {
          calculatedStock += _sizeQuantities[sz] ?? 0;
        }
        stock = stock ?? calculatedStock;
      }

      final builtDetails = _buildDetails().trim();
      final details = builtDetails.isNotEmpty
          ? builtDetails
          : (_originalDetails?.trim() ?? '');
      final InventoryProduct product;
      if (_isEditing) {
        product = await _inventoryService.updateProduct(
          productId: widget.existingProduct!.id,
          name: name,
          category: _selectedCategory!,
          price: price,
          minPrice: minPrice,
          maxPrice: maxPrice,
          details: details,
          description: _descriptionController.text.trim(),
          stockLeft: stock,
          inStock: _inStock,
          availableSizes: _hasSizeRequirement ? _availableSizes : const [],
          sizeQuantities: _hasSizeRequirement ? _sizeQuantities : const {},
          photoPaths: _photoPaths,
          keepImageUrls: _existingPhotoUrls,
        );
      } else {
        product = await _inventoryService.createProduct(
          name: name,
          category: _selectedCategory!,
          price: price,
          minPrice: minPrice,
          maxPrice: maxPrice,
          details: details,
          description: _descriptionController.text.trim(),
          stockLeft: stock,
          inStock: _inStock,
          availableSizes: _hasSizeRequirement ? _availableSizes : const [],
          sizeQuantities: _hasSizeRequirement ? _sizeQuantities : const {},
          photoPaths: _photoPaths,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(product);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        _isEditing
            ? context.s.failedUpdateProductRetry
            : context.s.failedAddProductRetry,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: AppTheme.body(size: 13, color: AppColors.white)),
        backgroundColor: AppColors.primaryPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _pickProductPhoto() async {
    if (_isPickingPhoto) return;
    if (_totalPhotoCount >= _maxPhotos) {
      _showMessage(context.s.maxPhotosAllowedMessage(_maxPhotos));
      return;
    }

    final s = context.s;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderGray,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.addProductPhoto,
                  style: AppTheme.headingSerif(
                    size: 18,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(s.chooseFromGallery),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: Text(s.takeAPhoto),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (source == null || !mounted) return;

    setState(() => _isPickingPhoto = true);
    try {
      final file = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 85,
      );
      if (file != null && mounted) {
        setState(() => _photoPaths.add(file.path));
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage(context.s.couldNotPickImage);
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  void _removePhotoAt(int index) {
    if (index < 0 || index >= _photoPaths.length) return;
    setState(() => _photoPaths.removeAt(index));
  }

  void _removeExistingPhotoAt(int index) {
    if (index < 0 || index >= _existingPhotoUrls.length) return;
    setState(() => _existingPhotoUrls.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: PremiumBackButton(
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
        centerTitle: true,
        title: Text(
          _isEditing ? context.s.editProduct : context.s.addProduct,
          style: AppTheme.headingSerif(size: 18, color: AppColors.primaryPurple),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 0,
                    child: _HeroBanner(
                      shopCategory: _shopCategory,
                      profile: _formProfile,
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: _FormCard(
                      icon: Icons.inventory_2_outlined,
                      title: context.s.productInformation,
                      children: [
                        _FormLabel(context.s.productNameRequired),
                        _TextField(
                          controller: _nameController,
                          hint: addProductNameHint(_formProfile, context.s),
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(context.s.categoryRequired),
                        _CategoryDropdownField(
                          value: _selectedCategory,
                          categories: _categories,
                          onChanged: _onCategoryChanged,
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(context.s.description),
                        _TextField(
                          controller: _descriptionController,
                          hint: addProductDescriptionHint(
                            _formProfile,
                            context.s,
                          ),
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 2,
                    child: _FormCard(
                      icon: Icons.payments_outlined,
                      title: context.s.pricingStock,
                      children: [
                        _FormLabel(context.s.minimumPrice),
                        _TextField(
                          controller: _minPriceController,
                          hint: context.s.priceHintMin,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(context.s.averagePrice),
                        _TextField(
                          controller: _priceController,
                          hint: context.s.priceHintAvg,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(context.s.maxPrice),
                        _TextField(
                          controller: _maxPriceController,
                          hint: context.s.priceHintMax,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.s.priceRangeHelp,
                          style: AppTheme.body(size: 11, color: AppColors.textGray, height: 1.35),
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(context.s.stockQuantity),
                        _TextField(
                          controller: _stockController,
                          hint: context.s.stockExampleHint,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borderGray),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.s.markInStock,
                                      style: AppTheme.body(
                                        size: 13,
                                        color: AppColors.textDark,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      context.s.productVisibleCustomers,
                                      style: AppTheme.body(size: 11, color: AppColors.textGray),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _inStock,
                                onChanged: (value) => setState(() => _inStock = value),
                                activeThumbColor: AppColors.white,
                                activeTrackColor: AppColors.primaryPurple,
                                inactiveThumbColor: AppColors.white,
                                inactiveTrackColor: AppColors.borderGray,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Size Requirement & Quantity-per-Size Card
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.lavender.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.12)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.straighten_rounded, size: 18, color: AppColors.primaryPurple),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Size Options & Quantities',
                                          style: AppTheme.body(
                                            size: 13,
                                            color: AppColors.primaryPurple,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          'Enable if product requires size choice (Apparel, Shoes, etc.)',
                                          style: AppTheme.body(size: 10.5, color: AppColors.textGray),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch(
                                    value: _hasSizeRequirement,
                                    onChanged: (val) {
                                      setState(() => _hasSizeRequirement = val);
                                    },
                                    activeThumbColor: AppColors.white,
                                    activeTrackColor: AppColors.primaryPurple,
                                    inactiveThumbColor: AppColors.white,
                                    inactiveTrackColor: AppColors.borderGray,
                                  ),
                                ],
                              ),
                              if (_hasSizeRequirement) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'Select Available Sizes:',
                                  style: AppTheme.body(size: 11.5, weight: FontWeight.w600),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: _sizePresets.map((sz) {
                                    final isSelected = _availableSizes.contains(sz);
                                    return FilterChip(
                                      label: Text(
                                        isSelected ? '$sz ✓' : '+ $sz',
                                        style: AppTheme.body(
                                          size: 12,
                                          color: isSelected ? AppColors.white : AppColors.primaryPurple,
                                          weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedColor: AppColors.primaryPurple,
                                      backgroundColor: AppColors.white,
                                      checkmarkColor: AppColors.white,
                                      showCheckmark: false,
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                      side: BorderSide(
                                        color: isSelected ? AppColors.primaryPurple : AppColors.borderGray,
                                      ),
                                      onSelected: (selected) {
                                        setState(() {
                                          if (selected) {
                                            if (!_availableSizes.contains(sz)) {
                                              _availableSizes.add(sz);
                                              _sizeQuantities[sz] = _sizeQuantities[sz] ?? 0;
                                            }
                                          } else {
                                            _availableSizes.remove(sz);
                                            _sizeQuantities.remove(sz);
                                          }
                                          _recalculateTotalStock();
                                        });
                                      },
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _customSizeController,
                                        style: AppTheme.body(size: 12),
                                        decoration: InputDecoration(
                                          hintText: 'Add custom size (e.g. 42, Free Size)',
                                          isDense: true,
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          filled: true,
                                          fillColor: AppColors.white,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(8),
                                            borderSide: const BorderSide(color: AppColors.borderGray),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primaryPurple,
                                        foregroundColor: AppColors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: () {
                                        final custom = _customSizeController.text.trim();
                                        if (custom.isNotEmpty && !_availableSizes.contains(custom)) {
                                          setState(() {
                                            _availableSizes.add(custom);
                                            _sizeQuantities[custom] = 0;
                                            _customSizeController.clear();
                                            _recalculateTotalStock();
                                          });
                                        }
                                      },
                                      child: const Text('Add', style: TextStyle(fontSize: 12)),
                                    ),
                                  ],
                                ),
                                if (_availableSizes.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    'Enter Quantity for Each Size:',
                                    style: AppTheme.body(size: 11.5, weight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 8),
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: _availableSizes.length,
                                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                                    itemBuilder: (context, idx) {
                                      final sz = _availableSizes[idx];
                                      final qty = _sizeQuantities[sz] ?? 0;
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: AppColors.white,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.borderGray),
                                        ),
                                        child: Row(
                                          children: [
                                            Text(
                                              'Size $sz',
                                              style: AppTheme.body(
                                                size: 13,
                                                weight: FontWeight.w700,
                                                color: AppColors.primaryPurple,
                                              ),
                                            ),
                                            const Spacer(),
                                            SizedBox(
                                              width: 90,
                                              child: TextFormField(
                                                initialValue: qty > 0 ? qty.toString() : '',
                                                keyboardType: TextInputType.number,
                                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                                style: AppTheme.body(size: 13),
                                                decoration: InputDecoration(
                                                  hintText: 'Qty (0)',
                                                  isDense: true,
                                                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                                  border: OutlineInputBorder(
                                                    borderRadius: BorderRadius.circular(6),
                                                    borderSide: const BorderSide(color: AppColors.borderGray),
                                                  ),
                                                ),
                                                onChanged: (val) {
                                                  final parsed = int.tryParse(val.trim()) ?? 0;
                                                  _sizeQuantities[sz] = parsed;
                                                  _recalculateTotalStock();
                                                },
                                              ),
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.close_rounded, size: 16, color: Colors.redAccent),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () {
                                                setState(() {
                                                  _availableSizes.remove(sz);
                                                  _sizeQuantities.remove(sz);
                                                  _recalculateTotalStock();
                                                });
                                              },
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: _FormCard(
                      icon: Icons.tune_rounded,
                      title: productDetailsSectionTitle(
                        _formProfile,
                        context.s,
                      ),
                      children: _buildProfileDetailFields(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: _FormCard(
                      icon: Icons.photo_camera_outlined,
                      title: context.s.productPhotos,
                      children: [
                        if (_maxProductsTotal != null || _maxProductsPerCategory != null) ...[
                          Text(
                            _maxProductsTotal != null
                                ? context.s.planUsageTotal(
                                    context.s.localizedPlanLabel(_planLabel),
                                    _totalProducts,
                                    _maxProductsTotal!,
                                  )
                                : _selectedCategory == null
                                    ? context.s.planUsageCategoryMax(
                                        context.s.localizedPlanLabel(_planLabel),
                                        _maxProductsPerCategory!,
                                      )
                                    : context.s.planUsageCategoryCount(
                                        context.s.localizedPlanLabel(_planLabel),
                                        _productsByCategory[_selectedCategory!] ?? 0,
                                        _maxProductsPerCategory!,
                                        context.s.catalogOptionLabel(
                                          _selectedCategory!,
                                        ),
                                      ),
                            style: AppTheme.body(
                              size: 11.5,
                              color: AppColors.primaryPurple,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          context.s.photosOptionalUpTo(_maxPhotos),
                          style: AppTheme.body(size: 11.5, height: 1.35),
                        ),
                        const SizedBox(height: 12),
                        _PhotoUploadGrid(
                          existingUrls: _existingPhotoUrls,
                          photoPaths: _photoPaths,
                          maxPhotos: _maxPhotos,
                          isPicking: _isPickingPhoto,
                          onAdd: _pickProductPhoto,
                          onRemoveExisting: _removeExistingPhotoAt,
                          onRemoveLocal: _removePhotoAt,
                        ),
                        if (_totalPhotoCount > 0) ...[
                          const SizedBox(height: 10),
                          Text(
                            context.s.photosAddedCount(
                              _totalPhotoCount,
                              _maxPhotos,
                            ),
                            style: AppTheme.body(
                              size: 11,
                              color: AppColors.primaryPurple,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: PremiumButton(
                label: _isEditing ? context.s.saveChanges : context.s.addProduct,
                expanded: true,
                isLoading: _isSubmitting,
                onPressed: _isSubmitting ? null : _onSubmit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({
    required this.shopCategory,
    required this.profile,
  });

  final String shopCategory;
  final AddProductFormProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryPurple, AppColors.neonPurple],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.s.listNewProduct,
                  style: AppTheme.body(
                    size: 17,
                    color: AppColors.white,
                    weight: FontWeight.w700,
                  ),
                ),
                if (shopCategory.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    shopCategory,
                    style: AppTheme.body(
                      size: 11,
                      color: AppColors.yellow,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  addProductHeroSubtitle(profile, context.s),
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.white.withValues(alpha: 0.88),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.add_box_outlined, color: AppColors.yellow, size: 34),
        ],
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primaryPurple),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTheme.body(
                  size: 15,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: AppTheme.body(
          size: 12,
          color: AppColors.textDark,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      scrollPadding: AppTheme.keyboardScrollPadding,
      style: AppTheme.body(size: 14, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTheme.body(
          size: 14,
          color: AppColors.textGray.withValues(alpha: 0.55),
        ),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.borderGray),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primaryPurple, width: 1.4),
        ),
      ),
    );
  }
}

class _CategoryDropdownField extends StatelessWidget {
  const _CategoryDropdownField({
    required this.value,
    required this.categories,
    required this.onChanged,
  });

  static const _createCategoryValue = '__create_category__';

  final String? value;
  final List<String> categories;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final hint = categories.isEmpty
        ? context.s.noCategoriesAddBelow
        : context.s.selectCategoryHint;
    // Flutter asserts value must be in items when non-null.
    final safeValue =
        value != null && categories.contains(value) ? value : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: safeValue,
          isExpanded: true,
          hint: Text(
            hint,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textGray.withValues(alpha: 0.55),
            ),
          ),
          items: [
            ...categories.map(
              (item) => DropdownMenuItem(
                value: item,
                child: Text(
                  context.s.catalogOptionLabel(item),
                  style: AppTheme.body(size: 14),
                ),
              ),
            ),
            DropdownMenuItem(
              value: _createCategoryValue,
              child: Row(
                children: [
                  const Icon(
                    Icons.add_circle_outline_rounded,
                    size: 18,
                    color: AppColors.primaryPurple,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.s.addCategory,
                    style: AppTheme.body(
                      size: 14,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          onChanged: onChanged,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textGray,
          ),
        ),
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  const _DropdownField({
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
  });

  final String? value;
  final String hint;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderGray),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textGray.withValues(alpha: 0.55),
            ),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    context.s.catalogOptionLabel(item),
                    style: AppTheme.body(size: 14),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textGray),
        ),
      ),
    );
  }
}

class _PhotoUploadGrid extends StatelessWidget {
  const _PhotoUploadGrid({
    required this.existingUrls,
    required this.photoPaths,
    required this.maxPhotos,
    required this.isPicking,
    required this.onAdd,
    required this.onRemoveExisting,
    required this.onRemoveLocal,
  });

  final List<String> existingUrls;
  final List<String> photoPaths;
  final int maxPhotos;
  final bool isPicking;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemoveExisting;
  final ValueChanged<int> onRemoveLocal;

  @override
  Widget build(BuildContext context) {
    final total = existingUrls.length + photoPaths.length;
    final showAdd = total < maxPhotos;
    final itemCount = total + (showAdd ? 1 : 0);

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.15,
      ),
      itemBuilder: (context, index) {
        if (showAdd && index == total) {
          return Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: isPicking ? null : onAdd,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primaryPurple.withValues(alpha: 0.2),
                  ),
                  color: AppColors.lavender.withValues(alpha: 0.45),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primaryPurple,
                            AppColors.neonPurple,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: isPicking
                          ? const Padding(
                              padding: EdgeInsets.all(10),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.yellow,
                              ),
                            )
                          : const Icon(
                              Icons.add_a_photo_outlined,
                              color: AppColors.yellow,
                              size: 20,
                            ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isPicking ? context.s.opening : context.s.addPhoto,
                      style: AppTheme.body(
                        size: 12,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final isExisting = index < existingUrls.length;
        final label = context.s.photoLabel(index + 1);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.14),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (isExisting)
                Image.network(
                  existingUrls[index],
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.lavender,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                )
              else
                Image.file(
                  File(photoPaths[index - existingUrls.length]),
                  fit: BoxFit.cover,
                ),
              Positioned(
                top: 6,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    label,
                    style: AppTheme.body(
                      size: 9,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Material(
                  color: AppColors.white,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: () {
                      if (isExisting) {
                        onRemoveExisting(index);
                      } else {
                        onRemoveLocal(index - existingUrls.length);
                      }
                    },
                    customBorder: const CircleBorder(),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Color(0xFFE53935),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
