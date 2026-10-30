import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import 'rider_coupon_service.dart';
import 'widgets/profile_sub_screen.dart';

class CouponsScreen extends StatefulWidget {
  const CouponsScreen({super.key});

  @override
  State<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends State<CouponsScreen> {
  final _controller = TextEditingController();
  final _service = RiderCouponService();
  bool _busy = false;
  String? _error;
  String? _success;
  RiderCouponValidation? _preview;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _validate() async {
    final code = _controller.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _success = null;
      _preview = null;
    });
    try {
      final preview = await _service.validate(code);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _busy = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not validate coupon';
        _busy = false;
      });
    }
  }

  Future<void> _redeem() async {
    final code = _controller.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _success = null;
    });
    try {
      final result = await _service.redeem(code);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _preview = null;
        _success = result.message;
        _controller.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            '${result.message}. Balance: ₹${result.promoCreditBalance}',
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not redeem coupon';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProfileSubScreenScaffold(
      title: 'Coupons',
      children: [
        Text(
          'Enter a Lane Cart promo code to add credit to your rider balance.',
          style: AppTheme.body(
            size: 13.5,
            color: AppColors.textDark.withValues(alpha: 0.72),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.1),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Coupon code',
                style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_-]')),
                ],
                decoration: InputDecoration(
                  hintText: 'e.g. RIDER50',
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onSubmitted: (_) => _validate(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: PremiumButton(
                      label: _busy ? '…' : 'Check',
                      showArrow: false,
                      onPressed: _busy ? null : _validate,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PremiumButton(
                      label: _busy ? '…' : 'Redeem',
                      showArrow: false,
                      onPressed: _busy ? null : _redeem,
                    ),
                  ),
                ],
              ),
              if (_preview != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPurple.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _preview!.message.isNotEmpty
                        ? _preview!.message
                        : '₹${_preview!.creditAmount} promo credit',
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: AppTheme.body(
                    size: 12.5,
                    color: Colors.red.shade700,
                  ),
                ),
              ],
              if (_success != null) ...[
                const SizedBox(height: 12),
                Text(
                  _success!,
                  style: AppTheme.body(
                    size: 12.5,
                    color: Colors.green.shade700,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
