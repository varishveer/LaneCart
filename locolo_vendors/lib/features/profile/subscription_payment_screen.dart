import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../home/catalog_compliance_helper.dart';
import '../home/widgets/catalog_limit_exceeded_dialog.dart';
import 'profile_service.dart';
import 'subscription_settings_screen.dart';
import 'widgets/profile_shared_widgets.dart';

class SubscriptionPaymentScreen extends StatefulWidget {
  const SubscriptionPaymentScreen({
    super.key,
    required this.selectedPlan,
    required this.activePlanId,
    this.existingRequest,
  });

  final SubscriptionPlanId selectedPlan;
  final SubscriptionPlanId activePlanId;
  final SubscriptionChangeRequest? existingRequest;

  @override
  State<SubscriptionPaymentScreen> createState() =>
      _SubscriptionPaymentScreenState();
}

class _SubscriptionPaymentScreenState extends State<SubscriptionPaymentScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _profileService = ProfileService();
  final _complianceHelper = CatalogComplianceHelper();
  SubscriptionChangeRequest? _request;
  SubscriptionPaymentPreview? _preview;
  final _utrController = TextEditingController();
  final _couponController = TextEditingController();
  Timer? _pollTimer;
  bool _cancelling = false;
  bool _checking = false;
  bool _submittingUtr = false;
  bool _loadingPreview = true;
  bool _applyingCoupon = false;
  String? _couponError;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _request = widget.existingRequest;
    if (_request?.paymentUtr != null && _request!.paymentUtr!.trim().isNotEmpty) {
      _utrController.text = _request!.paymentUtr!.trim();
      _startPolling();
    }
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    unawaited(_loadPreview());
  }

  void _startPolling() {
    _pollTimer ??= Timer.periodic(
      const Duration(seconds: 15),
      (_) => _checkApproval(silent: true),
    );
  }

  Future<void> _loadPreview({String? couponCode}) async {
    if (_request != null) {
      if (mounted) setState(() => _loadingPreview = false);
      return;
    }

    try {
      final preview = await _profileService.fetchSubscriptionPreview(
        widget.selectedPlan,
        couponCode: couponCode,
      );
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _loadingPreview = false;
        _loadError = null;
        _couponError = null;
        if (preview.couponCode.isNotEmpty) {
          _couponController.text = preview.couponCode;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (couponCode != null && couponCode.trim().isNotEmpty) {
        setState(() {
          _applyingCoupon = false;
          _couponError = error.message;
        });
        return;
      }
      setState(() {
        _loadingPreview = false;
        _loadError = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      if (couponCode != null && couponCode.trim().isNotEmpty) {
        setState(() {
          _applyingCoupon = false;
          _couponError = context.s.unableLoadPaymentDetails;
        });
        return;
      }
      setState(() {
        _loadingPreview = false;
        _loadError = context.s.unableLoadPaymentDetails;
      });
    }
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty || _applyingCoupon || _request != null) return;
    setState(() {
      _applyingCoupon = true;
      _couponError = null;
    });
    await _loadPreview(couponCode: code);
    if (mounted) setState(() => _applyingCoupon = false);
  }

  Future<void> _clearCoupon() async {
    if (_request != null) return;
    _couponController.clear();
    setState(() {
      _couponError = null;
      _loadingPreview = true;
    });
    await _loadPreview();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _utrController.dispose();
    _couponController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  SubscriptionPlan get _requestedPlan =>
      SubscriptionPlan.fromId(_request?.requestedPlanId ?? widget.selectedPlan);

  bool get _hasSubmittedRequest =>
      _request != null && _request!.hasSubmittedUtr;

  String get _qrPayload => _request?.qrPayload ?? _preview?.qrPayload ?? '';

  num get _amount => _request?.amount ?? _preview?.amount ?? 0;

  String get _upiId => _request?.upiId ?? _preview?.upiId ?? '';

  String get _payeeName => _request?.payeeName ?? _preview?.payeeName ?? '';

  String get _paymentNote =>
      _request?.paymentNote ?? _preview?.paymentNote ?? '';

  Future<void> _checkApproval({bool silent = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final lookup = await _profileService.fetchSubscriptionRequestLookup();
      if (!mounted) return;

      final pending = lookup.pending;
      if (pending != null) {
        setState(() {
          _request = pending;
          if (pending.paymentUtr != null &&
              pending.paymentUtr!.trim().isNotEmpty) {
            _utrController.text = pending.paymentUtr!.trim();
          }
        });
        if (!silent) {
          final s = context.s;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.primaryPurple,
              content: Text(
                pending.hasSubmittedUtr
                    ? s.utrWaitingApproval
                    : s.completePaymentSubmitUtr,
                style: AppTheme.body(size: 13, color: AppColors.white),
              ),
            ),
          );
        }
        return;
      }

      final payload = await _profileService.fetchProfile();
      if (!mounted) return;

      final billing = payload.billing;
      final planMatches =
          payload.profile.subscriptionPlan == _requestedPlan.id.name;
      final isNowActive =
          billing.subscriptionActive && !billing.subscriptionExpired;

      if (planMatches && isNowActive) {
        _pollTimer?.cancel();
        final compliance = await _complianceHelper.fetchCompliance();
        if (!mounted) return;
        Navigator.of(context).pop(_requestedPlan.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              context.s.planNowActive(_requestedPlan.localizedName(context.s)),
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
        if (!compliance.isCompliant) {
          await showCatalogLimitExceededDialog(
            context,
            compliance: compliance,
          );
        }
        return;
      }

      final latest = lookup.latest;
      if (latest != null &&
          latest.requestedPlanId == _requestedPlan.id &&
          latest.isRejected) {
        _pollTimer?.cancel();
        if (!mounted) return;
        final reason = latest.rejectionReason?.trim();
        if (!silent) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.primaryPurple,
              content: Text(
                (reason != null && reason.isNotEmpty)
                    ? context.s.subscriptionRejectedWithReason(reason)
                    : context.s.subscriptionRequestRejected,
                style: AppTheme.body(size: 13, color: AppColors.white),
              ),
            ),
          );
        }
        Navigator.of(context).pop(widget.activePlanId);
        return;
      }

      if (latest != null &&
          latest.requestedPlanId == _requestedPlan.id &&
          latest.isCancelled) {
        _pollTimer?.cancel();
        if (!mounted) return;
        if (!silent) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.primaryPurple,
              content: Text(
                context.s.subscriptionRequestCancelled,
                style: AppTheme.body(size: 13, color: AppColors.white),
              ),
            ),
          );
        }
        Navigator.of(context).pop(widget.activePlanId);
        return;
      }

      // Still waiting / unknown — don't treat as rejection on silent poll.
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              context.s.utrWaitingApproval,
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      }
    } on ApiException catch (error) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              error.message,
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      }
    } catch (_) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              context.s.unableCheckApproval,
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _cancelRequest() async {
    if (_cancelling) return;
    if (!_hasSubmittedRequest) {
      Navigator.of(context).pop(widget.activePlanId);
      return;
    }

    setState(() => _cancelling = true);
    try {
      await _profileService.cancelSubscriptionRequest();
      if (!mounted) return;
      Navigator.of(context).pop(widget.activePlanId);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            error.message,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            context.s.unableCancelRequest,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  Future<void> _submitUtr() async {
    if (_submittingUtr) return;

    final utr = _utrController.text.trim().toUpperCase();
    final utrValid = RegExp(r'^[A-Z0-9]{8,40}$').hasMatch(utr);
    if (!utrValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            context.s.utrLettersNumbersOnly,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
      return;
    }

    setState(() => _submittingUtr = true);
    try {
      final SubscriptionChangeRequest updated;
      if (!_hasSubmittedRequest) {
        updated = await _profileService.submitSubscriptionRequest(
          _requestedPlan.id,
          utr,
          couponCode: _preview?.couponCode.isNotEmpty == true
              ? _preview!.couponCode
              : _couponController.text.trim(),
        );
      } else {
        updated = await _profileService.submitSubscriptionPaymentUtr(utr);
      }
      if (!mounted) return;
      setState(() {
        _request = updated;
        _utrController.text = updated.paymentUtr ?? utr;
        _submittingUtr = false;
      });
      _startPolling();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            context.s.requestSentWithUtr,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submittingUtr = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            error.message,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _submittingUtr = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            context.s.unableSubmitUtr,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    }
  }

  Future<void> _openUpiApp() async {
    final payload = _qrPayload.trim();
    if (payload.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            context.s.paymentLinkNotReady,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
      return;
    }

    final uri = Uri.parse(payload);
    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              context.s.noUpiAppFound,
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            context.s.unableOpenUpiApp,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    }
  }

  String get _amountLabel {
    final value = _amount;
    if (value == value.roundToDouble()) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final plan = _requestedPlan;
    final planName = plan.localizedName(s);

    if (_loadingPreview) {
      return Scaffold(
        backgroundColor: const Color(0xFFF7F7F9),
        body: SafeArea(
          child: Column(
            children: [
              ProfileSubScreenHeader(
                title: s.payGetApproval,
                onBack: () => Navigator.of(context).pop(widget.activePlanId),
              ),
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primaryPurple),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF7F7F9),
        body: SafeArea(
          child: Column(
            children: [
              ProfileSubScreenHeader(
                title: s.payGetApproval,
                onBack: () => Navigator.of(context).pop(widget.activePlanId),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(size: 14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: ProfileSubScreenHeader(
                title: s.payGetApproval,
                onBack: () => Navigator.of(context).pop(widget.activePlanId),
              ),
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
                    child: _StatusBanner(
                      hasSubmittedRequest: _hasSubmittedRequest,
                      strings: s,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_request == null)
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 2,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                AppColors.primaryPurple.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Coupon code',
                              style: AppTheme.body(
                                size: 13,
                                color: AppColors.textDark,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            if ((_preview?.couponCode ?? '').isNotEmpty) ...[
                              Row(
                                children: [
                                  const Icon(
                                    Icons.local_offer_rounded,
                                    size: 18,
                                    color: AppColors.primaryPurple,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${_preview!.couponCode} · ₹${_preview!.couponDiscount} off',
                                      style: AppTheme.body(
                                        size: 13,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed:
                                        _applyingCoupon ? null : _clearCoupon,
                                    child: Text(
                                      'Remove',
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
                                      controller: _couponController,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      decoration: InputDecoration(
                                        hintText: 'Enter code',
                                        isDense: true,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  PremiumButton(
                                    label: _applyingCoupon ? '…' : 'Apply',
                                    showArrow: false,
                                    size: PremiumButtonSize.compact,
                                    onPressed:
                                        _applyingCoupon ? null : _applyCoupon,
                                  ),
                                ],
                              ),
                            ],
                            if (_couponError != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                _couponError!,
                                style: AppTheme.body(
                                  size: 12,
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (_request == null) const SizedBox(height: 16),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primaryPurple.withValues(alpha: 0.12),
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
                        children: [
                          Text(
                            s.scanToPay,
                            style: AppTheme.headingSerif(
                              size: 22,
                              color: AppColors.primaryPurple,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AppTheme.rich(
                            s.planAmountFixed(planName, _amountLabel),
                            style: AppTheme.body(
                              size: 13,
                              color: AppColors.textGray,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.scanQrUpiPrefilled(_amountLabel),
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              size: 12,
                              color: AppColors.textDark.withValues(alpha: 0.72),
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.borderGray),
                            ),
                            child: _qrPayload.trim().isEmpty
                                ? SizedBox(
                                    width: 220,
                                    height: 220,
                                    child: Center(
                                      child: Text(
                                        s.qrNotAvailable,
                                        style: AppTheme.body(
                                          size: 13,
                                          color: AppColors.textGray,
                                        ),
                                      ),
                                    ),
                                  )
                                : QrImageView(
                                    data: _qrPayload,
                                    version: QrVersions.auto,
                                    size: 220,
                                    backgroundColor: AppColors.white,
                                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                                  ),
                          ),
                          const SizedBox(height: 14),
                          PremiumButton(
                            label: s.payInUpiApp(_amountLabel),
                            expanded: true,
                            size: PremiumButtonSize.compact,
                            onPressed: _openUpiApp,
                          ),
                          const SizedBox(height: 16),
                          _InfoRow(
                            label: s.upiIdLabel,
                            value: _upiId,
                          ),
                          if (_upiId.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: _upiId),
                                  );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      backgroundColor: AppColors.primaryPurple,
                                      content: Text(
                                        s.upiIdCopied,
                                        style: AppTheme.body(
                                          size: 13,
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 16),
                                label: Text(s.copyUpiId),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          _InfoRow(
                            label: s.payeeLabel,
                            value: _payeeName,
                          ),
                          const SizedBox(height: 8),
                          _InfoRow(
                            label: s.amountLabel,
                            value: s.amountLocked(_amountLabel),
                          ),
                          if (_paymentNote.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            _InfoRow(
                              label: s.noteLabel,
                              value: _paymentNote,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 3,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primaryPurple.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.enterUtrToVerify,
                            style: AppTheme.body(
                              size: 14,
                              color: AppColors.textDark,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.copyUtrAfterPayment,
                            style: AppTheme.body(
                              size: 12,
                              color: AppColors.textGray,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _utrController,
                            textCapitalization: TextCapitalization.characters,
                            scrollPadding: AppTheme.keyboardScrollPadding,
                            decoration: InputDecoration(
                              hintText: context.s.utrHintExample,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          PremiumButton(
                            label: _hasSubmittedRequest
                                ? s.updateUtr
                                : s.submitUtrForVerification,
                            expanded: true,
                            size: PremiumButtonSize.compact,
                            isLoading: _submittingUtr,
                            onPressed:
                                _submittingUtr ? null : () => _submitUtr(),
                          ),
                          if (_hasSubmittedRequest) ...[
                            const SizedBox(height: 10),
                            Text(
                              s.utrSubmittedWaiting,
                              style: AppTheme.body(
                                size: 12,
                                color: AppColors.primaryPurple,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 4,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.lavender,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.howItWorks,
                            style: AppTheme.body(
                              size: 14,
                              color: AppColors.textDark,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.howItWorksSteps,
                            style: AppTheme.body(
                              size: 12.5,
                              color: AppColors.textGray,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 5,
                    child: PremiumButton(
                      label: _checking ? s.checking : s.checkApprovalStatus,
                      expanded: true,
                      isLoading: _checking,
                      onPressed: _checking ? null : () => _checkApproval(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 6,
                    child: TextButton(
                      onPressed: _cancelling ? null : _cancelRequest,
                      child: Text(
                        _cancelling
                            ? s.cancelling
                            : _hasSubmittedRequest
                                ? s.cancelRequest
                                : s.goBack,
                        style: AppTheme.body(
                          size: 13,
                          color: AppColors.textGray,
                          weight: FontWeight.w600,
                        ),
                      ),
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

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.hasSubmittedRequest,
    required this.strings,
  });

  final bool hasSubmittedRequest;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: hasSubmittedRequest
              ? const [AppColors.primaryPurple, AppColors.neonPurple]
              : [
                  AppColors.primaryPurple.withValues(alpha: 0.92),
                  AppColors.neonPurple.withValues(alpha: 0.92),
                ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            hasSubmittedRequest
                ? Icons.hourglass_top_rounded
                : Icons.qr_code_scanner_rounded,
            color: AppColors.yellow,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasSubmittedRequest
                      ? strings.waitingAdminApproval
                      : strings.completePaymentFirst,
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.white,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasSubmittedRequest
                      ? strings.utrSubmittedActivatePlan
                      : strings.scanPaySubmitUtr,
                  style: AppTheme.body(
                    size: 11.5,
                    color: AppColors.white.withValues(alpha: 0.9),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(
            label,
            style: AppTheme.body(
              size: 12,
              color: AppColors.textGray,
              weight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: AppTheme.rich(
            value,
            style: AppTheme.body(
              size: 12.5,
              color: AppColors.textDark,
              weight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
