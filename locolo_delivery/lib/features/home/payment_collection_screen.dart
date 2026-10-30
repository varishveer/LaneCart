import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/session/rider_data_refresh.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'cart_delivery_service.dart';
import 'models/delivery_order.dart';

/// After delivery proof: rider chooses Cash or Online (Uzaif QR).
class PaymentCollectionScreen extends StatefulWidget {
  const PaymentCollectionScreen({super.key, required this.order});

  final DeliveryOrder order;

  @override
  State<PaymentCollectionScreen> createState() =>
      _PaymentCollectionScreenState();
}

enum _PayMode { none, cash, online }

class _PaymentCollectionScreenState extends State<PaymentCollectionScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _cartDelivery = CartDeliveryService();
  final _picker = ImagePicker();

  _PayMode _mode = _PayMode.none;
  DoorPaymentPreview? _preview;
  bool _loadingPreview = true;
  bool _submitting = false;
  String? _error;
  File? _paymentProofImage;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
    _loadPreview();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  String get _orderApiId {
    final backend = widget.order.backendId.trim();
    return backend.isNotEmpty ? backend : widget.order.id;
  }

  Future<void> _loadPreview() async {
    setState(() {
      _loadingPreview = true;
      _error = null;
    });
    try {
      final preview = await _cartDelivery.fetchDoorPayment(_orderApiId);
      if (!mounted) return;
      if (preview.collected) {
        Navigator.of(context).pop(
          widget.order.copyWith(
            needsDoorPayment: false,
            doorPaymentMethod: preview.method,
            status: DeliveryOrderStatus.completed,
          ),
        );
        return;
      }
      setState(() {
        _preview = preview;
        _loadingPreview = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingPreview = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _capturePaymentProof() async {
    try {
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        maxWidth: 1600,
      );
      if (shot == null || !mounted) return;
      setState(() => _paymentProofImage = File(shot.path));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.couldNotOpenCamera),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
    }
  }

  Future<void> _pickPaymentProofGallery() async {
    try {
      final shot = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 75,
        maxWidth: 1600,
      );
      if (shot == null || !mounted) return;
      setState(() => _paymentProofImage = File(shot.path));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.cameraPermissionError),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
    }
  }

  Future<void> _confirm(String method) async {
    if (_submitting) return;
    final s = context.s;
    if (method == 'online' && _paymentProofImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.paymentProofRequired),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final updated = await _cartDelivery.confirmDoorPayment(
        orderId: _orderApiId,
        method: method,
        paymentProofImagePath: _paymentProofImage?.path,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            method == 'cash' ? s.cashCollectedDone : s.onlinePaidDone,
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      Navigator.of(context).pop(
        updated.copyWith(needsDoorPayment: false),
      );
      RiderDataRefresh.instance.notifyChanged();
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final amountLabel =
        _preview?.amountLabel ?? widget.order.amountLabel;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(
          widget.order.copyWith(needsDoorPayment: true),
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.shellBg,
        body: SafeArea(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  border: Border(
                    bottom:
                        BorderSide(color: AppColors.borderGray, width: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.paymentCollection,
                        style: AppTheme.headingSerif(
                          size: 20,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      widget.order.id,
                      style: AppTheme.body(
                        size: 12,
                        color: AppColors.textGray,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loadingPreview
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: AppTheme.body(
                                      size: 14,
                                      color: AppColors.textGray,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  PremiumButton(
                                    label: s.retry,
                                    onPressed: _loadPreview,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                            children: [
                              StaggeredEntrance(
                                controller: _entranceController,
                                index: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        AppColors.primaryPurple,
                                        AppColors.neonPurple,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.totalToCollect,
                                        style: AppTheme.body(
                                          size: 13,
                                          color: AppColors.white
                                              .withValues(alpha: 0.85),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      AppTheme.numberText(
                                        amountLabel,
                                        size: 32,
                                        color: AppColors.white,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        s.howCustomerPaying,
                                        style: AppTheme.body(
                                          size: 13,
                                          color: AppColors.yellow,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              StaggeredEntrance(
                                controller: _entranceController,
                                index: 1,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _ModeChip(
                                        label: s.cash,
                                        selected: _mode == _PayMode.cash,
                                        onTap: () => setState(
                                          () => _mode = _PayMode.cash,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _ModeChip(
                                        label: s.onlinePay,
                                        selected: _mode == _PayMode.online,
                                        onTap: () => setState(
                                          () => _mode = _PayMode.online,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (_mode == _PayMode.cash)
                                StaggeredEntrance(
                                  controller: _entranceController,
                                  index: 2,
                                  child: _CashBlock(
                                    amountLabel: amountLabel,
                                    busy: _submitting,
                                    onCollected: () => _confirm('cash'),
                                  ),
                                ),
                              if (_mode == _PayMode.online &&
                                  _preview != null)
                                StaggeredEntrance(
                                  controller: _entranceController,
                                  index: 2,
                                  child: _OnlineBlock(
                                    preview: _preview!,
                                    busy: _submitting,
                                    proofImage: _paymentProofImage,
                                    onCapture: _capturePaymentProof,
                                    onPickGallery: _pickPaymentProofGallery,
                                    onClearProof: () => setState(
                                      () => _paymentProofImage = null,
                                    ),
                                    onPaid: () => _confirm('online'),
                                  ),
                                ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryPurple : AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTheme.body(
              size: 15,
              color: selected ? AppColors.white : AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _CashBlock extends StatelessWidget {
  const _CashBlock({
    required this.amountLabel,
    required this.busy,
    required this.onCollected,
  });

  final String amountLabel;
  final bool busy;
  final VoidCallback onCollected;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.collectCash,
            style: AppTheme.headingSerif(
              size: 17,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.customerMustPayCash(amountLabel),
            style: AppTheme.body(size: 13, color: AppColors.textGray),
          ),
          const SizedBox(height: 18),
          PremiumButton(
            label: busy ? s.saving : s.cashCollected,
            expanded: true,
            showArrow: false,
            onPressed: busy ? null : onCollected,
          ),
        ],
      ),
    );
  }
}

class _OnlineBlock extends StatelessWidget {
  const _OnlineBlock({
    required this.preview,
    required this.busy,
    required this.proofImage,
    required this.onCapture,
    required this.onPickGallery,
    required this.onClearProof,
    required this.onPaid,
  });

  final DoorPaymentPreview preview;
  final bool busy;
  final File? proofImage;
  final VoidCallback onCapture;
  final VoidCallback onPickGallery;
  final VoidCallback onClearProof;
  final VoidCallback onPaid;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.payToName(preview.payeeName),
            style: AppTheme.headingSerif(
              size: 17,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            preview.upiId,
            style: AppTheme.body(
              size: 13,
              color: AppColors.textGray,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderGray),
              ),
              child: QrImageView(
                data: preview.qrPayload,
                size: 200,
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              s.amountWithValue(preview.amountLabel),
              style: AppTheme.body(
                size: 14,
                color: AppColors.primaryPurple,
                weight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            s.paymentProofTitle,
            style: AppTheme.body(
              size: 14,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.paymentProofHint,
            style: AppTheme.body(size: 12, color: AppColors.textGray),
          ),
          const SizedBox(height: 12),
          if (proofImage != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                proofImage!,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: busy ? null : onClearProof,
              child: Text(
                s.removePhoto,
                style: AppTheme.body(size: 13, color: const Color(0xFFC62828)),
              ),
            ),
            const SizedBox(height: 8),
          ] else
            Row(
              children: [
                Expanded(
                  child: PremiumButton(
                    label: s.takeProofPhoto,
                    expanded: true,
                    showArrow: false,
                    outlined: true,
                    onPressed: busy ? null : onCapture,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PremiumButton(
                    label: s.pickFromGallery,
                    expanded: true,
                    showArrow: false,
                    outlined: true,
                    onPressed: busy ? null : onPickGallery,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),
          PremiumButton(
            label: busy ? s.saving : s.customerPaid,
            expanded: true,
            showArrow: false,
            onPressed: (busy || proofImage == null) ? null : onPaid,
          ),
        ],
      ),
    );
  }
}
