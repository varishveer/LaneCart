import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/cart/cart_store.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// Coupon code field for cart / payment checkout.
class CheckoutCouponField extends StatefulWidget {
  const CheckoutCouponField({super.key});

  @override
  State<CheckoutCouponField> createState() => _CheckoutCouponFieldState();
}

class _CheckoutCouponFieldState extends State<CheckoutCouponField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: CartStore.instance.appliedCouponCode,
    );
    CartStore.instance.addListener(_syncFromStore);
  }

  @override
  void dispose() {
    CartStore.instance.removeListener(_syncFromStore);
    _controller.dispose();
    super.dispose();
  }

  void _syncFromStore() {
    final applied = CartStore.instance.appliedCouponCode;
    if (applied.isNotEmpty && _controller.text.toUpperCase() != applied) {
      _controller.text = applied;
    }
    if (mounted) setState(() {});
  }

  Future<void> _apply() async {
    FocusScope.of(context).unfocus();
    await CartStore.instance.applyCoupon(_controller.text);
  }

  Future<void> _remove() async {
    _controller.clear();
    await CartStore.instance.clearCoupon();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final store = CartStore.instance;
    final hasCoupon = store.hasCoupon;
    final applying = store.couponApplying;
    final error = store.couponError;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.couponCode,
            style: AppTheme.body(
              size: 13,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (hasCoupon) ...[
            Row(
              children: [
                const Icon(
                  Icons.local_offer_rounded,
                  size: 18,
                  color: AppColors.neonPurple,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${store.appliedCouponCode} · ${s.couponApplied}',
                    style: AppTheme.body(
                      size: 13,
                      color: AppColors.textDark,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: applying ? null : _remove,
                  child: Text(
                    s.removeCoupon,
                    style: AppTheme.body(
                      size: 12.5,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                      LengthLimitingTextInputFormatter(32),
                    ],
                    decoration: InputDecoration(
                      hintText: s.enterCouponCode,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: AppColors.primaryPurple.withValues(alpha: 0.15),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: AppColors.primaryPurple.withValues(alpha: 0.15),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                    style: AppTheme.body(
                      size: 13,
                      color: AppColors.textDark,
                      weight: FontWeight.w600,
                    ),
                    onSubmitted: (_) => _apply(),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    onPressed: applying ? null : _apply,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                      foregroundColor: AppColors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: applying
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : Text(
                            s.applyCoupon,
                            style: AppTheme.body(
                              size: 13,
                              color: AppColors.white,
                              weight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
          if (error != null && error.isNotEmpty && !hasCoupon) ...[
            const SizedBox(height: 8),
            Text(
              error,
              style: AppTheme.body(
                size: 12,
                color: const Color(0xFFC62828),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
