import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/config/app_config.dart';
import '../../core/enquiry/enquiry_order_store.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/mock/enquiry_mock_data.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/profile/profile_store.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/phone_validation.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';
import 'enquiry_order_success_screen.dart';

class EnquiryOrderScreen extends StatefulWidget {
  const EnquiryOrderScreen({
    super.key,
    required this.enquiry,
  });

  final EnquiryItem enquiry;

  static Future<void> open(BuildContext context, EnquiryItem enquiry) {
    return Navigator.of(context).push(
      FadeSlidePageRoute<void>(
        page: EnquiryOrderScreen(enquiry: enquiry),
      ),
    );
  }

  @override
  State<EnquiryOrderScreen> createState() => _EnquiryOrderScreenState();
}

class _EnquiryOrderScreenState extends State<EnquiryOrderScreen> {
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _noteController = TextEditingController();
  final _orderStore = EnquiryOrderStore.instance;

  int _quantity = 1;
  bool _isSubmitting = false;

  EnquiryItem get enquiry => widget.enquiry;

  int get _unitPrice => enquiry.orderPrice ?? 0;
  int get _subtotal => _unitPrice * _quantity;

  bool get _canPlace =>
      !_isSubmitting &&
      enquiry.canRequestOrder &&
      _nameController.text.trim().length >= 2 &&
      PhoneValidation.isValidIndianMobile(_mobileController.text);

  @override
  void initState() {
    super.initState();
    _prefillFromProfile();
  }

  void _prefillFromProfile() {
    final profile = ProfileStore.instance;
    if (profile.name.trim().length >= 2) {
      _nameController.text = profile.name.trim();
    }
    if (PhoneValidation.isValidIndianMobile(profile.mobile)) {
      _mobileController.text =
          PhoneValidation.normalizeIndianMobile(profile.mobile);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  Future<void> _placeOrder() async {
    if (_isSubmitting) return;
    final s = context.s;
    if (!enquiry.canRequestOrder) {
      showAppWarning(context, s.enquiryNotReadyToOrder);
      return;
    }
    if (_nameController.text.trim().length < 2) {
      showAppWarning(context, s.enterFullNameMin2);
      return;
    }
    final mobileError = PhoneValidation.validationError(_mobileController.text);
    if (mobileError != null) {
      showAppWarning(context, mobileError);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final order = await _orderStore.place(
        enquiry: enquiry,
        quantity: _quantity,
        customerName: _nameController.text.trim(),
        customerMobile:
            PhoneValidation.normalizeIndianMobile(_mobileController.text),
        deliveryNote: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      await EnquiryOrderSuccessScreen.open(
        context,
        enquiry: enquiry,
        order: order,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: const Color(0xFFE53935),
          content: Text(
            s.couldNotPlaceEnquiryOrder,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final hasPhoto =
        enquiry.photoPath != null && enquiry.photoPath!.trim().isNotEmpty;
    final marketShort = enquiry.market.split(',').first.trim();
    final existingOrder = _orderStore.orderForEnquiry(enquiry.id);

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                child: Row(
                  children: [
                    _CircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.enquiryOrderTitle,
                            style: AppTheme.headingSerif(
                              size: 22,
                              color: AppColors.primaryPurple,
                            ),
                          ),
                          Text(
                            enquiry.id,
                            style: AppTheme.body(size: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    16 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE8F4FF), Color(0xFFE8F8FF)],
                        ),
                        border: Border.all(
                          color: AppColors.primaryPurple.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.verified_outlined,
                            color: AppColors.neonPurple,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.checkoutOnlyForEnquiryMatch,
                              style: AppTheme.body(
                                size: 12.5,
                                height: 1.35,
                                color: AppColors.textDark,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (existingOrder != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8FAF3),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.mint.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          s.alreadyPlacedEnquiryOrder(existingOrder.id),
                          style: AppTheme.body(
                            size: 12.5,
                            color: AppColors.textDark,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      s.matchedProductTitle,
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: AppSurfaces.productCard(),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SizedBox(
                              width: 92,
                              height: 108,
                              child: hasPhoto
                                  ? Image.file(
                                      File(enquiry.photoPath!),
                                      cacheWidth: 300,
                                      cacheHeight: 300,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _PhotoFallback(
                                        color: enquiry.accentColor,
                                      ),
                                    )
                                  : _PhotoFallback(color: enquiry.accentColor),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  enquiry.productName,
                                  style: AppTheme.body(
                                    size: 15,
                                    color: AppColors.textDark,
                                    weight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  enquiry.orderMatchNote ?? enquiry.description,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(size: 12, height: 1.35),
                                ),
                                const SizedBox(height: 10),
                                AppTheme.numberText(
                                  '₹${_formatPrice(_unitPrice)}',
                                  size: 17,
                                  color: AppColors.primaryPurple,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      s.quantity,
                      style: AppTheme.body(
                        size: 14,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _QtyButton(
                          icon: Icons.remove_rounded,
                          onTap: _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '$_quantity',
                            style: AppTheme.body(
                              size: 16,
                              color: AppColors.textDark,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _QtyButton(
                          icon: Icons.add_rounded,
                          onTap: _quantity < 99
                              ? () => setState(() => _quantity++)
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      s.deliveryDetailsTitle,
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _OrderField(
                      controller: _nameController,
                      label: s.yourNameLabel,
                      hint: s.fullName,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    _OrderField(
                      controller: _mobileController,
                      label: s.mobileNumber,
                      hint: s.mobileHintDigits69,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    _OrderField(
                      controller: _noteController,
                      label: s.deliveryNoteOptionalLabel,
                      hint: s.deliveryNoteHint,
                      maxLines: 2,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2EBF3)),
                      ),
                      child: Column(
                        children: [
                          _SummaryRow(
                            label: s.market,
                            value: marketShort,
                          ),
                          const SizedBox(height: 8),
                          _SummaryRow(
                            label: s.delivery,
                            value: AppConfig.deliveryModel == 'same_day'
                                ? s.sameDay
                                : AppConfig.deliveryModel,
                          ),
                          const SizedBox(height: 8),
                          _SummaryRow(
                            label: s.subtotal,
                            value: '₹${_formatPrice(_subtotal)}',
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SafeArea(
                  top: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_canPlace && !_isSubmitting)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            _nameController.text.trim().length < 2 ||
                                    !PhoneValidation.isValidIndianMobile(
                                      _mobileController.text,
                                    )
                                ? s.addNameAndValidMobile
                                : s.completeDetailsToPlaceEnquiryOrder,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(size: 11.5),
                          ),
                        ),
                      PremiumButton(
                        label: s.placeEnquiryOrderCta,
                        expanded: true,
                        showArrow: false,
                        icon: Icons.local_shipping_outlined,
                        isLoading: _isSubmitting,
                        onPressed: _isSubmitting ? null : _placeOrder,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.paymentOnlineComingSoon(AppBrand.name),
                        textAlign: TextAlign.center,
                        style: AppTheme.body(size: 11, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback({this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color ?? AppColors.lavender,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: AppColors.primaryPurple.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.lavender,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 18,
            color: onTap == null
                ? AppColors.textGray.withValues(alpha: 0.4)
                : AppColors.primaryPurple,
          ),
        ),
      ),
    );
  }
}

class _OrderField extends StatelessWidget {
  const _OrderField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.onChanged,
    this.keyboardType,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.body(
            size: 13,
            color: AppColors.textDark,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: keyboardType,
          maxLines: maxLines,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          style: AppTheme.body(size: 13.5, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTheme.body(size: 13, color: AppColors.textGray),
            filled: true,
            fillColor: AppColors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE2EBF3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE2EBF3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AppColors.primaryPurple,
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppTheme.body(size: 12.5)),
        const Spacer(),
        Text(
          value,
          style: AppTheme.body(
            size: bold ? 14 : 12.5,
            color: AppColors.textDark,
            weight: bold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: const CircleBorder(),
      elevation: 2.5,
      shadowColor: AppColors.primaryPurple.withValues(alpha: 0.28),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: AppColors.primaryPurple, size: 22),
        ),
      ),
    );
  }
}
