import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../auth/auth_service.dart';
import 'models/shop_details.dart';
import 'profile_service.dart';
import 'widgets/profile_photo_sheet.dart';
import 'widgets/profile_shared_widgets.dart';

class EditShopDetailsScreen extends StatefulWidget {
  const EditShopDetailsScreen({super.key, required this.initialDetails});

  final ShopDetails initialDetails;

  @override
  State<EditShopDetailsScreen> createState() => _EditShopDetailsScreenState();
}

class _EditShopDetailsScreenState extends State<EditShopDetailsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final TextEditingController _shopNameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _marketController;
  late final TextEditingController _locationController;
  late final TextEditingController _ownerNameController;
  late final TextEditingController _mobileController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _paymentUtrIdController;

  String? _paymentQrUrl;
  String? _pendingPaymentQrPath;
  bool _isSaving = false;
  bool _isPickingPaymentQr = false;
  final _profileService = ProfileService();
  final _imagePicker = ImagePicker();
  List<String> _categories = [];
  List<String> _markets = [];

  Future<void> _loadCategories() async {
    try {
      final list = await AuthService().fetchCategories();
      if (mounted) {
        setState(() => _categories = list);
      }
    } catch (_) {}
  }

  Future<void> _loadMarkets() async {
    try {
      final list = await AuthService().fetchMarkets();
      if (mounted) {
        setState(() => _markets = list);
      }
    } catch (_) {}
  }

  bool get _hasPaymentQr =>
      (_pendingPaymentQrPath != null && _pendingPaymentQrPath!.isNotEmpty) ||
      (_paymentQrUrl != null && _paymentQrUrl!.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadMarkets();
    final details = widget.initialDetails;
    _shopNameController = TextEditingController(text: details.shopName);
    _categoryController = TextEditingController(text: details.category);
    _marketController = TextEditingController(text: details.market);
    _locationController = TextEditingController(text: details.location);
    _ownerNameController = TextEditingController(text: details.ownerName);
    _mobileController = TextEditingController(text: details.mobile);
    _descriptionController = TextEditingController(text: details.description);
    _paymentUtrIdController =
        TextEditingController(text: details.paymentUtrId ?? '');
    _paymentQrUrl = details.paymentQrUrl;
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _shopNameController.dispose();
    _categoryController.dispose();
    _marketController.dispose();
    _locationController.dispose();
    _ownerNameController.dispose();
    _mobileController.dispose();
    _descriptionController.dispose();
    _paymentUtrIdController.dispose();
    super.dispose();
  }

  Future<void> _pickPaymentQr() async {
    if (_isPickingPaymentQr) return;
    setState(() => _isPickingPaymentQr = true);
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() {
        _pendingPaymentQrPath = file.path;
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage(context.s.couldNotPickImage);
    } finally {
      if (mounted) setState(() => _isPickingPaymentQr = false);
    }
  }

  Future<void> _saveDetails() async {
    final shopName = _shopNameController.text.trim();
    final category = _categoryController.text.trim();
    final market = _marketController.text.trim();
    final location = _locationController.text.trim();
    final ownerName = _ownerNameController.text.trim();
    final mobile = _mobileController.text.trim();
    final paymentUtrId = _paymentUtrIdController.text.trim();

    if (shopName.isEmpty) {
      _showMessage(context.s.pleaseEnterYourShopName);
      return;
    }
    if (category.isEmpty) {
      _showMessage(context.s.pleaseSelectBusinessCategory);
      return;
    }
    if (market.isEmpty) {
      _showMessage(context.s.pleaseEnterMarketLocation);
      return;
    }
    if (location.isEmpty) {
      _showMessage(context.s.pleaseEnterShopLocation);
      return;
    }
    if (ownerName.isEmpty) {
      _showMessage(context.s.pleaseEnterOwnerName);
      return;
    }
    if (mobile.length < 10) {
      _showMessage(context.s.pleaseEnterValidMobile);
      return;
    }
    if (paymentUtrId.isEmpty) {
      _showMessage(context.s.pleaseEnterPaymentUtrId);
      return;
    }
    final normalizedPaymentId = paymentUtrId.contains('@')
        ? paymentUtrId.toLowerCase()
        : paymentUtrId.toUpperCase();
    final isVpa = RegExp(
      r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z][a-zA-Z0-9.\-_]{1,63}$',
    ).hasMatch(normalizedPaymentId);
    final isUtr = RegExp(r'^[A-Z0-9]{8,40}$').hasMatch(normalizedPaymentId);
    if (!isVpa && !isUtr) {
      _showMessage(context.s.pleaseEnterValidPaymentUtrId);
      return;
    }
    if (!_hasPaymentQr) {
      _showMessage(context.s.pleaseUploadPaymentQr);
      return;
    }

    setState(() => _isSaving = true);
    try {
      var payload = await _profileService.updateProfile(
        shopName: shopName,
        category: category,
        market: market,
        location: location,
        ownerName: ownerName,
        mobile: mobile,
        description: _descriptionController.text.trim(),
        paymentUtrId: normalizedPaymentId,
      );

      if (_pendingPaymentQrPath != null &&
          _pendingPaymentQrPath!.isNotEmpty) {
        payload = await _profileService.uploadPaymentQr(_pendingPaymentQrPath!);
      }

      if (!mounted) return;
      Navigator.of(context).pop(payload.profile);
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context.s.unableSaveShopDetails);
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
    final qrPreviewPath = _pendingPaymentQrPath ?? _paymentQrUrl;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: ProfileSubScreenHeader(title: s.editShopDetails),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: ProfileHeroCard(
                      icon: Icons.storefront_rounded,
                      label: s.shopProfile,
                      value: widget.initialDetails.shopName,
                      subtitle: s.updateInfoVisibleCustomers,
                    ),
                  ),
                  const SizedBox(height: 14),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 2,
                    child: _FormSectionCard(
                      icon: Icons.storefront_rounded,
                      title: s.businessDetails,
                      children: [
                        _FormLabel(s.shopName),
                        _TextFormField(
                          controller: _shopNameController,
                          hint: s.shopNameChikanHint,
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(s.businessCategory),
                        if (_categories.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _categories.map((cat) {
                              final isSelected =
                                  _categoryController.text.trim() == cat.trim();
                              return ChoiceChip(
                                label: Text(
                                  cat,
                                  style: AppTheme.body(
                                    size: 12,
                                    weight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppColors.white
                                        : AppColors.textDark,
                                  ),
                                ),
                                selected: isSelected,
                                selectedColor: AppColors.primaryPurple,
                                backgroundColor: AppColors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: BorderSide(
                                    color: isSelected
                                        ? AppColors.primaryPurple
                                        : AppColors.borderGray,
                                  ),
                                ),
                                onSelected: (selected) {
                                  setState(() {
                                    _categoryController.text =
                                        selected ? cat : '';
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 8),
                        ],
                        _TextFormField(
                          controller: _categoryController,
                          hint: s.selectCategoryHint,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(s.marketLocation),
                        if (_markets.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _markets.map((m) {
                              final isSelected =
                                  _marketController.text.trim() == m.trim();
                              return ChoiceChip(
                                label: Text(
                                  m,
                                  style: AppTheme.body(
                                    size: 12,
                                    weight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppColors.white
                                        : AppColors.textDark,
                                  ),
                                ),
                                selected: isSelected,
                                selectedColor: AppColors.primaryPurple,
                                backgroundColor: AppColors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: BorderSide(
                                    color: isSelected
                                        ? AppColors.primaryPurple
                                        : AppColors.borderGray,
                                  ),
                                ),
                                onSelected: (selected) {
                                  setState(() {
                                    _marketController.text =
                                        selected ? m : '';
                                  });
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 8),
                        ],
                        _TextFormField(
                          controller: _marketController,
                          hint: s.marketLocationHint,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(s.shopAddress),
                        _TextFormField(
                          controller: _locationController,
                          hint: s.shopAddressHint,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(s.shopDescription),
                        _TextFormField(
                          controller: _descriptionController,
                          hint: s.shopDescriptionHint,
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: _FormSectionCard(
                      icon: Icons.badge_outlined,
                      title: s.contactInfo,
                      children: [
                        _FormLabel(s.ownerName),
                        _TextFormField(
                          controller: _ownerNameController,
                          hint: s.fullLegalNameHint,
                        ),
                        const SizedBox(height: 12),
                        _FormLabel(s.mobileNumber),
                        _TextFormField(
                          controller: _mobileController,
                          hint: s.tenDigitMobileHint,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: _FormSectionCard(
                      icon: Icons.qr_code_2_rounded,
                      title: s.paymentDetails,
                      children: [
                        _FormLabel(s.paymentUtrIdLabel),
                        _TextFormField(
                          controller: _paymentUtrIdController,
                          hint: s.paymentUtrIdHint,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.paymentUtrIdSubtitle,
                          style: AppTheme.body(size: 11, height: 1.35),
                        ),
                        const SizedBox(height: 14),
                        _FormLabel(
                          _hasPaymentQr ? s.currentPaymentQr : s.paymentQr,
                        ),
                        GestureDetector(
                          onTap: _isPickingPaymentQr ? null : _pickPaymentQr,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.primaryPurple
                                    .withValues(alpha: 0.14),
                              ),
                            ),
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(
                                    height: 160,
                                    width: double.infinity,
                                    child: _isPickingPaymentQr
                                        ? const Center(
                                            child: CircularProgressIndicator(
                                              color: AppColors.primaryPurple,
                                            ),
                                          )
                                        : _hasPaymentQr
                                            ? buildProfilePhotoImage(
                                                photoPath: qrPreviewPath,
                                                fit: BoxFit.contain,
                                              )
                                            : const ColoredBox(
                                                color: AppColors.lavender,
                                                child: Icon(
                                                  Icons.qr_code_2_rounded,
                                                  size: 48,
                                                  color:
                                                      AppColors.primaryPurple,
                                                ),
                                              ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _hasPaymentQr
                                      ? s.replacePaymentQr
                                      : s.uploadPaymentQr,
                                  style: AppTheme.body(
                                    size: 13,
                                    color: AppColors.primaryPurple,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.tapToReplaceQr,
                                  textAlign: TextAlign.center,
                                  style: AppTheme.body(
                                    size: 11,
                                    color: AppColors.textGray,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 5,
                    child: PremiumButton(
                      label: s.saveChanges,
                      expanded: true,
                      borderRadius: 16,
                      isLoading: _isSaving,
                      onPressed: _isSaving ? null : _saveDetails,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormSectionCard extends StatelessWidget {
  const _FormSectionCard({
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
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
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 15,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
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

class _TextFormField extends StatelessWidget {
  const _TextFormField({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      onChanged: onChanged,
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
