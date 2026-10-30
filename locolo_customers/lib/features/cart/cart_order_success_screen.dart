import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/payment/payment_method.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_surfaces.dart';
import '../shell/customer_shell_screen.dart';

class CartOrderSuccessScreen extends StatefulWidget {
  const CartOrderSuccessScreen({
    super.key,
    required this.order,
    required this.paymentMethod,
    this.paymentDetail,
  });

  final Map<String, dynamic> order;
  final PaymentMethod paymentMethod;
  final String? paymentDetail;

  static Future<void> open(
    BuildContext context, {
    required Map<String, dynamic> order,
    required PaymentMethod paymentMethod,
    String? paymentDetail,
  }) {
    return Navigator.of(context).pushReplacement(
      FadeSlidePageRoute<void>(
        page: CartOrderSuccessScreen(
          order: order,
          paymentMethod: paymentMethod,
          paymentDetail: paymentDetail,
        ),
      ),
    );
  }

  @override
  State<CartOrderSuccessScreen> createState() => _CartOrderSuccessScreenState();
}

class _CartOrderSuccessScreenState extends State<CartOrderSuccessScreen>
    with TickerProviderStateMixin {
  late final AnimationController _enterController;
  late final AnimationController _exitController;
  late final AnimationController _pulseController;
  late final Animation<double> _iconFade;
  late final Animation<double> _iconScale;
  late final Animation<double> _ringScale;
  late final Animation<double> _ringOpacity;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _detailFade;
  late final Animation<double> _exitOpacity;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _iconFade = CurvedAnimation(
      parent: _enterController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _iconScale = Tween<double>(begin: 0.72, end: 1).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: const Interval(0.0, 0.78, curve: Curves.easeOutBack),
      ),
    );
    _ringScale = Tween<double>(begin: 0.55, end: 1.18).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: const Interval(0.08, 0.9, curve: Curves.easeOutCubic),
      ),
    );
    _ringOpacity = Tween<double>(begin: 0.45, end: 0).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
      ),
    );
    _textFade = CurvedAnimation(
      parent: _enterController,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    _detailFade = CurvedAnimation(
      parent: _enterController,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _exitOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _exitController, curve: Curves.easeInOutCubic),
    );

    _enterController.forward();
    Future.delayed(const Duration(milliseconds: 2400), _finish);
  }

  Future<void> _finish() async {
    if (!mounted) return;
    await _exitController.forward();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      FadeSlidePageRoute<void>(
        duration: const Duration(milliseconds: 480),
        offsetY: 12,
        page: const CustomerShellScreen(initialTabIndex: 0),
      ),
      (_) => false,
    );
  }

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  @override
  void dispose() {
    _enterController.dispose();
    _exitController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final marketShort =
        widget.order['market']?.toString().split(',').first.trim() ??
            AppBrand.market.split(',').first.trim();
    final orderNo = widget.order['orderNumber']?.toString() ??
        widget.order['id']?.toString() ??
        '';
    final itemCount = (widget.order['itemCount'] as num?)?.toInt() ?? 0;
    final subtotal = (widget.order['subtotal'] as num?)?.toInt() ?? 0;
    final paymentLine = widget.paymentMethod == PaymentMethod.cod
        ? s.cashOnDelivery
        : widget.paymentMethod == PaymentMethod.upi
            ? s.paymentVerificationPending
            : '${widget.paymentMethod.title(s)}'
                '${widget.paymentDetail != null && widget.paymentDetail!.isNotEmpty ? ' · ${widget.paymentDetail}' : ''}';

    return FadeTransition(
      opacity: _exitOpacity,
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF3F9FF),
                Color(0xFFE8F4FF),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 168,
                      height: 168,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          FadeTransition(
                            opacity: _ringOpacity,
                            child: ScaleTransition(
                              scale: _ringScale,
                              child: Container(
                                width: 168,
                                height: 168,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.primaryPurple
                                        .withValues(alpha: 0.18),
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          FadeTransition(
                            opacity: _iconFade,
                            child: ScaleTransition(
                              scale: _iconScale,
                              child: ScaleTransition(
                                scale: Tween<double>(begin: 1, end: 1.04).animate(
                                  CurvedAnimation(
                                    parent: _pulseController,
                                    curve: Curves.easeInOut,
                                  ),
                                ),
                                child: Container(
                                  width: 112,
                                  height: 112,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFE8FAF3),
                                        Color(0xFFD6F0FF),
                                      ],
                                    ),
                                    boxShadow: AppSurfaces.softLiftRoundTinted(
                                      AppColors.primaryPurple,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    size: 58,
                                    color: AppColors.primaryPurple,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    FadeTransition(
                      opacity: _textFade,
                      child: SlideTransition(
                        position: _textSlide,
                        child: Column(
                          children: [
                            Text(
                              widget.paymentMethod == PaymentMethod.upi
                                  ? s.upiOrderRequestSubmitted
                                  : s.orderPlacedSuccessfully,
                              textAlign: TextAlign.center,
                              style: AppTheme.headingSerif(
                                size: 30,
                                color: AppColors.primaryPurple,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              widget.paymentMethod == PaymentMethod.upi
                                  ? s.upiOrderRequestSubmittedHint
                                  : s.willConfirmNextDayDeliveryIn(
                                      AppBrand.name,
                                      marketShort,
                                    ),
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                size: 14,
                                color: AppColors.textGray,
                                weight: FontWeight.w500,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FadeTransition(
                      opacity: _detailFade,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primaryPurple.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Column(
                          children: [
                            if (orderNo.isNotEmpty) ...[
                              Text(
                                orderNo,
                                style: AppTheme.body(
                                  size: 17,
                                  color: AppColors.primaryPurple,
                                  weight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              '${s.itemsCount(itemCount)} · ₹${_formatPrice(subtotal)}',
                              style: AppTheme.body(size: 12.5),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              paymentLine,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                size: 12,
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
            ),
          ),
        ),
      ),
    );
  }
}
