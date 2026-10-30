import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/api_client.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/support/legal_links.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_back_button.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'auth_service.dart';
import 'vendor_auth_router.dart';

class RegisterShopScreen extends StatefulWidget {
  const RegisterShopScreen({super.key});

  @override
  State<RegisterShopScreen> createState() => _RegisterShopScreenState();
}

class _RegisterShopScreenState extends State<RegisterShopScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  final _shopNameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _marketController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _paymentUtrIdController = TextEditingController();

  final _imagePicker = ImagePicker();
  final _authService = AuthService();

  String? _shopPhotoPath;
  String? _paymentQrPath;
  bool _isPickingShopPhoto = false;
  bool _isPickingPaymentQr = false;
  bool _isSubmitting = false;
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  bool get _shopPhotoUploaded =>
      _shopPhotoPath != null && _shopPhotoPath!.isNotEmpty;

  bool get _paymentQrUploaded =>
      _paymentQrPath != null && _paymentQrPath!.isNotEmpty;

  List<String> _categories = [];
  List<String> _markets = [];

  Future<void> _loadCategories() async {
    try {
      final list = await _authService.fetchCategories();
      if (mounted) {
        setState(() => _categories = list);
      }
    } catch (_) {}
  }

  Future<void> _loadMarkets() async {
    try {
      final list = await _authService.fetchMarkets();
      if (mounted) {
        setState(() => _markets = list);
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadMarkets();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _termsTap = TapGestureRecognizer()..onTap = () => LegalLinks.openTerms();
    _privacyTap = TapGestureRecognizer()..onTap = () => LegalLinks.openPrivacy();
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    _entranceController.dispose();
    _shopNameController.dispose();
    _categoryController.dispose();
    _marketController.dispose();
    _ownerNameController.dispose();
    _mobileController.dispose();
    _paymentUtrIdController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({required bool forPaymentQr}) async {
    if (_isPickingShopPhoto || _isPickingPaymentQr) return;

    setState(() {
      if (forPaymentQr) {
        _isPickingPaymentQr = true;
      } else {
        _isPickingShopPhoto = true;
      }
    });
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file != null && mounted) {
        setState(() {
          if (forPaymentQr) {
            _paymentQrPath = file.path;
          } else {
            _shopPhotoPath = file.path;
          }
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            context.s.couldNotOpenGallery,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPickingShopPhoto = false;
          _isPickingPaymentQr = false;
        });
      }
    }
  }

  Future<void> _onSubmit() async {
    if (_isSubmitting) return;

    final shopName = _shopNameController.text.trim();
    final category = _categoryController.text.trim();
    final market = _marketController.text.trim();
    final ownerName = _ownerNameController.text.trim();
    final mobile = _mobileController.text.trim();
    final paymentUtrId = _paymentUtrIdController.text.trim();

    if (shopName.isEmpty) {
      _showMessage(context.s.pleaseEnterShopName);
      return;
    }
    if (ownerName.isEmpty) {
      _showMessage(context.s.pleaseEnterOwnerName);
      return;
    }
    if (!RegExp(r'^\d{10}$').hasMatch(mobile)) {
      _showMessage(context.s.pleaseEnterValidMobile);
      return;
    }
    if (_shopPhotoPath == null || _shopPhotoPath!.isEmpty) {
      _showMessage(context.s.pleaseUploadShopPhoto);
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
    if (_paymentQrPath == null || _paymentQrPath!.isEmpty) {
      _showMessage(context.s.pleaseUploadPaymentQr);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final result = await _authService.registerShop(
        shopName: shopName,
        ownerName: ownerName,
        mobile: mobile,
        category: category,
        market: market,
        paymentUtrId: normalizedPaymentId,
        shopPhotoPath: _shopPhotoPath!,
        paymentQrPath: _paymentQrPath!,
      );
      if (!mounted) return;
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final credentials = data['credentials'] as Map<String, dynamic>? ?? {};
      final vendor = data['vendor'] as Map<String, dynamic>? ?? {};
      final message = result['message']?.toString() ??
          context.s.registrationReceived;
      _showSuccessDialog(
        message: message,
        mobile: credentials['mobile']?.toString() ?? mobile,
        password: credentials['password']?.toString() ?? '',
        vendor: vendor,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage(context.s.registrationFailed);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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

  void _showSuccessDialog({
    required String message,
    required String mobile,
    required String password,
    required Map<String, dynamic> vendor,
  }) {
    showPremiumDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          context.s.applicationSubmitted,
          style: AppTheme.headingSerif(size: 20),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message, style: AppTheme.body(size: 14, height: 1.4)),
              const SizedBox(height: 16),
              Text(
                context.s.saveLoginDetails,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              _CredentialTile(label: context.s.phoneNumber, value: mobile),
              const SizedBox(height: 8),
              _CredentialTile(label: context.s.password, value: password),
              const SizedBox(height: 10),
              Text(
                context.s.loggedInPendingApproval,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.textGray,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        actions: [
          PremiumButton(
            label: context.s.continueLabel,
            size: PremiumButtonSize.compact,
            onPressed: () {
              Navigator.of(dialogContext).pop();
              VendorAuthRouter.openHomeForVendor(context, vendor);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.lavender, AppColors.offWhite, AppColors.white],
                stops: [0, 0.4, 1],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      PremiumBackButton(
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.shopRegistration,
                          style: AppTheme.headingSerif(
                            size: 20,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      24 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: _HeroBanner(),
            ),
            const SizedBox(height: 14),
            StaggeredEntrance(
              controller: _entranceController,
              index: 1,
              child: _FormSectionCard(
                icon: Icons.storefront_rounded,
                title: s.businessDetails,
                children: [
                  _FormLabel(s.shopName),
                  _TextFormField(
                    controller: _shopNameController,
                    hint: s.shopNameExampleHint,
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
                              _categoryController.text = selected ? cat : '';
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
                              _marketController.text = selected ? m : '';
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
                ],
              ),
            ),
            const SizedBox(height: 12),
            StaggeredEntrance(
              controller: _entranceController,
              index: 2,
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
                    hint: s.mobilePlaceholder,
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
              index: 3,
              child: _FormSectionCard(
                icon: Icons.verified_user_outlined,
                title: s.verification,
                children: [
                  _UploadTile(
                    icon: Icons.photo_camera_outlined,
                    title: s.shopPhoto,
                    subtitle: _shopPhotoUploaded
                        ? s.photoSelectedFromGallery
                        : s.shopPhotoSubtitle,
                    isUploaded: _shopPhotoUploaded,
                    isLoading: _isPickingShopPhoto,
                    photoPath: _shopPhotoPath,
                    onTap: () => _pickImage(forPaymentQr: false),
                  ),
                  const SizedBox(height: 12),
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
                  const SizedBox(height: 12),
                  _UploadTile(
                    icon: Icons.qr_code_2_rounded,
                    title: s.paymentQr,
                    subtitle: _paymentQrUploaded
                        ? s.qrSelectedFromGallery
                        : s.paymentQrSubtitle,
                    isUploaded: _paymentQrUploaded,
                    isLoading: _isPickingPaymentQr,
                    photoPath: _paymentQrPath,
                    onTap: () => _pickImage(forPaymentQr: true),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            StaggeredEntrance(
              controller: _entranceController,
              index: 4,
              child: _SubmitButton(
                isLoading: _isSubmitting,
                onPressed: _onSubmit,
                label: s.submitApplication,
              ),
            ),
            const SizedBox(height: 14),
            StaggeredEntrance(
              controller: _entranceController,
              index: 5,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: AppTheme.body(size: 13),
                    children: [
                      TextSpan(text: '${s.alreadyHaveShop} '),
                      TextSpan(
                        text: s.loginHere,
                        style: AppTheme.body(
                          size: 13,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            StaggeredEntrance(
              controller: _entranceController,
              index: 6,
              child: Text.rich(
                TextSpan(
                  style: AppTheme.body(
                    size: 10.5,
                    color: AppColors.textGray.withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                  children: [
                    TextSpan(text: s.bySubmittingYouAgree),
                    TextSpan(
                      text: s.termsOfService,
                      style: AppTheme.body(
                        size: 10.5,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w700,
                      ),
                      recognizer: _termsTap,
                    ),
                    const TextSpan(text: ' · '),
                    TextSpan(
                      text: s.privacyPolicy,
                      style: AppTheme.body(
                        size: 10.5,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w700,
                      ),
                      recognizer: _privacyTap,
                    ),
                    TextSpan(text: '. ${s.registrationReviewNote}'),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryPurple, AppColors.neonPurple],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.24),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.joinMarketplace,
                  style: AppTheme.headingSerif(size: 22, color: AppColors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  s.joinMarketplaceBody,
                  style: AppTheme.body(
                    size: 12.5,
                    color: AppColors.white.withValues(alpha: 0.9),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: AppColors.yellow,
              size: 24,
            ),
          ),
        ],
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
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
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
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.infoBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppColors.primaryPurple),
              ),
              const SizedBox(width: 10),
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

class _TextFormField extends StatelessWidget {
  const _TextFormField({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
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

class _UploadTile extends StatefulWidget {
  const _UploadTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isUploaded,
    required this.onTap,
    this.isLoading = false,
    this.photoPath,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isUploaded;
  final bool isLoading;
  final String? photoPath;
  final VoidCallback onTap;

  @override
  State<_UploadTile> createState() => _UploadTileState();
}

class _UploadTileState extends State<_UploadTile> {
  double _scale = 1;

  Future<void> _handleTap() async {
    if (widget.isLoading) return;
    setState(() => _scale = 0.96);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    setState(() => _scale = 1);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        widget.photoPath != null && widget.photoPath!.isNotEmpty;

    return AnimatedScale(
      scale: _scale,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        width: double.infinity,
        decoration: BoxDecoration(
          color: widget.isUploaded
              ? AppColors.primaryPurple.withValues(alpha: 0.04)
              : AppColors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: widget.isUploaded
                ? AppColors.primaryPurple
                : AppColors.borderGray,
            radius: 14,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.isLoading ? null : _handleTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      transitionBuilder: (child, animation) {
                        return ScaleTransition(scale: animation, child: child);
                      },
                      child: widget.isLoading
                          ? const SizedBox(
                              key: ValueKey('loading'),
                              width: 48,
                              height: 48,
                              child: Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.primaryPurple,
                                ),
                              ),
                            )
                          : hasPhoto
                              ? ClipRRect(
                                  key: ValueKey(widget.photoPath),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.file(
                                    File(widget.photoPath!),
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Container(
                                  key: const ValueKey('icon'),
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    color: AppColors.infoBg,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    widget.icon,
                                    size: 24,
                                    color: AppColors.primaryPurple,
                                  ),
                                ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        size: 11.5,
                        color: AppColors.textGray,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          widget.isUploaded
                              ? Icons.check_rounded
                              : Icons.photo_library_outlined,
                          size: 15,
                          color: AppColors.primaryPurple,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.isLoading
                              ? context.s.openingGallery
                              : widget.isUploaded
                                  ? context.s.changePhoto
                                  : context.s.uploadPhoto,
                          style: AppTheme.body(
                            size: 12,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius),
        ),
      );

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = distance + dashWidth;
        canvas.drawPath(
          metric.extractPath(distance, end.clamp(0, metric.length)),
          paint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _SubmitButton extends StatefulWidget {
  const _SubmitButton({
    required this.isLoading,
    required this.onPressed,
    required this.label,
  });

  final bool isLoading;
  final VoidCallback onPressed;
  final String label;

  @override
  State<_SubmitButton> createState() => _SubmitButtonState();
}

class _SubmitButtonState extends State<_SubmitButton> {
  double _scale = 1;

  Future<void> _handleTap() async {
    if (widget.isLoading) return;
    setState(() => _scale = 0.97);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    setState(() => _scale = 1);
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _scale,
      duration: const Duration(milliseconds: 120),
      child: PremiumButton(
        label: widget.label,
        expanded: true,
        icon: Icons.send_rounded,
        showArrow: false,
        isLoading: widget.isLoading,
        onPressed: widget.isLoading ? null : _handleTap,
      ),
    );
  }
}

class _CredentialTile extends StatelessWidget {
  const _CredentialTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.lavender.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppTheme.body(
              size: 10,
              color: AppColors.textGray,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          AppTheme.numberText(
            value,
            size: 15,
            color: AppColors.textDark,
          ),
        ],
      ),
    );
  }
}
