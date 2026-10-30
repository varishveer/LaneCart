import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/payment/payment_processor.dart';
import '../../../core/payment/upi_payment_service.dart';
import '../../../core/payment/upi_qr.dart';
import '../../../core/payment/upi_validation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/premium_button.dart';

class UpiPaymentPanel extends StatefulWidget {
  const UpiPaymentPanel({
    super.key,
    required this.amountInr,
    required this.onPaymentComplete,
    required this.formatPrice,
    this.isPlacingOrder = false,
  });

  final int amountInr;
  final Future<void> Function(PaymentResult result) onPaymentComplete;
  final String Function(int) formatPrice;
  final bool isPlacingOrder;

  @override
  State<UpiPaymentPanel> createState() => _UpiPaymentPanelState();
}

class _UpiPaymentPanelState extends State<UpiPaymentPanel> {
  final _upiIdController = TextEditingController();
  final _service = UpiPaymentService();
  UpiMerchantConfig? _merchant;
  String? _configError;
  bool _loadingConfig = true;
  bool _sending = false;
  String? _lastTxnId;

  bool get _canConfirm {
    return _merchant != null &&
        UpiValidation.isValid(_upiIdController.text) &&
        !_sending &&
        !widget.isPlacingOrder;
  }

  String? get _qrPayload {
    final merchant = _merchant;
    if (merchant == null || widget.amountInr < 1) return null;
    return UpiQr.buildPayload(
      merchantVpa: merchant.merchantVpa,
      merchantName: merchant.merchantName,
      amountInr: widget.amountInr,
      note: 'Lane Cart order',
    );
  }

  @override
  void initState() {
    super.initState();
    _loadMerchantConfig();
  }

  @override
  void didUpdateWidget(covariant UpiPaymentPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amountInr != widget.amountInr) {
      setState(() => _lastTxnId = null);
    }
  }

  @override
  void dispose() {
    _upiIdController.dispose();
    super.dispose();
  }

  Future<void> _loadMerchantConfig() async {
    setState(() {
      _loadingConfig = true;
      _configError = null;
    });
    try {
      final config = await _service.fetchMerchantConfig();
      if (!mounted) return;
      setState(() {
        _merchant = config;
        _loadingConfig = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingConfig = false;
        _configError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _confirmPayment() async {
    if (_sending || widget.isPlacingOrder || _merchant == null) return;
    final s = context.s;

    final upiError = UpiValidation.validationError(_upiIdController.text);
    if (upiError != null) {
      showAppWarning(context, upiError);
      return;
    }

    final upiId = UpiValidation.normalize(_upiIdController.text);
    setState(() => _sending = true);

    try {
      final intent = await _service.createRequest(
        customerVpa: upiId,
        amountInr: widget.amountInr,
        upiAppId: 'qr',
        upiAppName: 'QR Scan',
      );

      await _service.confirmCustomerPaid(intent.transactionId);
      if (!mounted) return;

      setState(() => _lastTxnId = intent.transactionId);

      await widget.onPaymentComplete(
        PaymentResult(
          success: true,
          transactionId: intent.transactionId,
          detail:
              'QR · $upiId → ${intent.merchantName} (${intent.merchantVpa})',
          message: s.placingOrder,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      showAppWarning(
        context,
        error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _copyMerchantVpa() async {
    final vpa = _merchant?.merchantVpa ?? '';
    if (vpa.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: vpa));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(context.s.upiIdCopied),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final busy = _sending || widget.isPlacingOrder;
    final qrPayload = _qrPayload;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavender.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_loadingConfig)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else if (_configError != null) ...[
            Text(
              _configError!,
              style: AppTheme.body(size: 13, color: AppColors.textGray),
            ),
            const SizedBox(height: 10),
            PremiumButton(
              label: s.retry,
              expanded: true,
              size: PremiumButtonSize.compact,
              showArrow: false,
              onPressed: _loadMerchantConfig,
            ),
          ] else if (_merchant != null) ...[
            Text(
              _merchant!.merchantName,
              textAlign: TextAlign.center,
              style: AppTheme.headingSerif(
                size: 20,
                color: AppColors.primaryPurple,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              s.payAmountViaQr('₹${widget.formatPrice(widget.amountInr)}'),
              textAlign: TextAlign.center,
              style: AppTheme.body(
                size: 13,
                color: AppColors.textGray,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryPurple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primaryPurple.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                s.payExactAmount('₹${widget.formatPrice(widget.amountInr)}'),
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  size: 15,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderGray),
                ),
                child: qrPayload == null
                    ? const SizedBox(
                        width: 220,
                        height: 220,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : QrImageView(
                        key: ValueKey('upi-qr-${widget.amountInr}-$qrPayload'),
                        data: qrPayload,
                        version: QrVersions.auto,
                        size: 220,
                        backgroundColor: AppColors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                      ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.dynamicQrAmountHint,
              textAlign: TextAlign.center,
              style: AppTheme.body(
                size: 11,
                color: AppColors.textGray,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${s.merchantUpiLabel}: ${_merchant!.merchantVpa}',
              textAlign: TextAlign.center,
              style: AppTheme.body(
                size: 12.5,
                color: AppColors.textDark,
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton(
                onPressed: _copyMerchantVpa,
                child: Text(
                  s.copyShopUpiId,
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Text(
              s.scanAnyUpiAppHint,
              textAlign: TextAlign.center,
              style: AppTheme.body(
                size: 11.5,
                color: AppColors.textGray,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.yourUpiIdForMatching,
              style: AppTheme.body(
                size: 13,
                color: AppColors.textDark,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _upiIdController,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              scrollPadding: const EdgeInsets.only(bottom: 140),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (_canConfirm) _confirmPayment();
              },
              style: AppTheme.body(size: 14, color: AppColors.textDark),
              decoration: InputDecoration(
                hintText: s.upiIdHintExample,
                hintStyle: AppTheme.body(size: 13, color: AppColors.textGray),
                filled: true,
                fillColor: AppColors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: AppColors.primaryPurple.withValues(alpha: 0.12),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: AppColors.primaryPurple.withValues(alpha: 0.12),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: AppColors.primaryPurple.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ),
            if (_lastTxnId != null) ...[
              const SizedBox(height: 8),
              Text(
                s.lastTxnLabel(_lastTxnId!),
                style: AppTheme.body(
                  size: 11,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          PremiumButton(
            label: widget.isPlacingOrder
                ? s.placingOrder
                : _sending
                    ? s.confirmingPayment
                    : s.paidViaQrContinue(
                        widget.formatPrice(widget.amountInr),
                      ),
            showArrow: false,
            icon: Icons.check_rounded,
            size: PremiumButtonSize.compact,
            expanded: true,
            isLoading: busy,
            onPressed: _canConfirm ? _confirmPayment : null,
          ),
        ],
      ),
    );
  }
}
