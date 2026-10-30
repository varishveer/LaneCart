import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/orders/return_request_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';

/// Post-delivery damaged-product return / exchange flow.
class OrderReturnScreen extends StatefulWidget {
  const OrderReturnScreen({
    super.key,
    required this.orderApiId,
    required this.orderNumber,
  });

  final String orderApiId;
  final String orderNumber;

  static Future<bool?> open(
    BuildContext context, {
    required String orderApiId,
    required String orderNumber,
  }) {
    return Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OrderReturnScreen(
          orderApiId: orderApiId,
          orderNumber: orderNumber,
        ),
      ),
    );
  }

  @override
  State<OrderReturnScreen> createState() => _OrderReturnScreenState();
}

class _OrderReturnScreenState extends State<OrderReturnScreen> {
  final _service = ReturnRequestService();
  final _noteController = TextEditingController();
  final _selected = <String>{};

  ReturnEligibility? _eligibility;
  String? _exchangeProductId;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.getEligibility(widget.orderApiId);
      if (!mounted) return;
      setState(() {
        _eligibility = data;
        _loading = false;
        if (data.lineOptions.length == 1) {
          _selected.add(data.lineOptions.first.productId);
        }
        _syncExchangeSelection();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _syncExchangeSelection() {
    final eligibility = _eligibility;
    if (eligibility == null) return;
    final candidates = <ReturnExchangeCandidate>[];
    for (final line in eligibility.lineOptions) {
      if (!_selected.contains(line.productId)) continue;
      candidates.addAll(line.exchangeCandidates);
    }
    if (candidates.isEmpty) {
      _exchangeProductId = null;
      return;
    }
    if (_exchangeProductId == null ||
        !candidates.any((c) => c.productId == _exchangeProductId)) {
      _exchangeProductId = candidates.first.productId;
    }
  }

  String get _resolvedType {
    final eligibility = _eligibility;
    if (eligibility == null) return 'refund';
    for (final line in eligibility.lineOptions) {
      if (_selected.contains(line.productId) && line.exchangeAvailable) {
        return 'exchange';
      }
    }
    return 'refund';
  }

  Future<void> _submit() async {
    final s = context.s;
    if (_selected.isEmpty) {
      showAppWarning(context, s.selectProductsToReturn);
      return;
    }
    setState(() => _submitting = true);
    try {
      final result = await _service.submit(
        orderId: widget.orderApiId,
        productIds: _selected.toList(),
        reasonNote: _noteController.text.trim(),
        selectedExchangeProductId: _exchangeProductId,
      );
      if (!mounted) return;
      showAppWarning(
        context,
        result.type == 'exchange'
            ? s.exchangeRequestSubmitted(result.requestNumber)
            : s.refundRequestSubmitted(result.requestNumber),
        error: false,
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      showAppWarning(
        context,
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final eligibility = _eligibility;
    final type = _resolvedType;

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                child: Row(
                  children: [
                    Material(
                      color: AppColors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primaryPurple,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.returnOrExchange,
                        style: AppTheme.headingSerif(
                          size: 22,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: AppTheme.body(size: 14),
                              ),
                            ),
                          )
                        : eligibility == null
                            ? const SizedBox.shrink()
                            : ListView(
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  24 +
                                      MediaQuery.viewInsetsOf(context).bottom,
                                ),
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                children: [
                                  Text(
                                    '${s.orderLabel} ${widget.orderNumber}',
                                    style: AppTheme.body(
                                      size: 13,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    s.returnPolicyDamagedOnly,
                                    style: AppTheme.body(
                                      size: 13,
                                      height: 1.4,
                                      color: AppColors.textGray,
                                    ),
                                  ),
                                  if (!eligibility.eligible) ...[
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: AppSurfaces.card(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        eligibility.openRequest != null
                                            ? s.returnAlreadyOpen
                                            : (eligibility.reason.isNotEmpty
                                                ? eligibility.reason
                                                : s.returnNotAvailable),
                                        style: AppTheme.body(
                                          size: 13.5,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ] else ...[
                                    const SizedBox(height: 16),
                                    Text(
                                      s.selectDamagedProducts,
                                      style: AppTheme.body(
                                        size: 14,
                                        weight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    for (final line
                                        in eligibility.lineOptions) ...[
                                      _ReturnLineTile(
                                        line: line,
                                        selected:
                                            _selected.contains(line.productId),
                                        formatPrice: _formatPrice,
                                        onToggle: () {
                                          setState(() {
                                            if (_selected
                                                .contains(line.productId)) {
                                              _selected.remove(line.productId);
                                            } else {
                                              _selected.add(line.productId);
                                            }
                                            _syncExchangeSelection();
                                          });
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: AppColors.lavender
                                            .withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: AppColors.primaryPurple
                                              .withValues(alpha: 0.12),
                                        ),
                                      ),
                                      child: Text(
                                        type == 'exchange'
                                            ? s.systemChoseExchange
                                            : s.systemChoseRefund,
                                        style: AppTheme.body(
                                          size: 13,
                                          height: 1.4,
                                          weight: FontWeight.w700,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                    if (type == 'exchange') ...[
                                      const SizedBox(height: 14),
                                      Text(
                                        s.chooseExchangeProduct,
                                        style: AppTheme.body(
                                          size: 13.5,
                                          weight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      for (final line
                                          in eligibility.lineOptions)
                                        if (_selected
                                                .contains(line.productId) &&
                                            line.exchangeCandidates.isNotEmpty)
                                          for (final candidate
                                              in line.exchangeCandidates)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 8,
                                              ),
                                              child: _ExchangeChoiceTile(
                                                candidate: candidate,
                                                selected:
                                                    _exchangeProductId ==
                                                    candidate.productId,
                                                formatPrice: _formatPrice,
                                                onTap: () => setState(
                                                  () => _exchangeProductId =
                                                      candidate.productId,
                                                ),
                                              ),
                                            ),
                                    ],
                                    const SizedBox(height: 14),
                                    Text(
                                      s.optionalNote,
                                      style: AppTheme.body(
                                        size: 13,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _noteController,
                                      maxLines: 3,
                                      scrollPadding:
                                          const EdgeInsets.only(bottom: 120),
                                      style: AppTheme.body(size: 13.5),
                                      decoration: InputDecoration(
                                        hintText: s.describeDamageHint,
                                        hintStyle: AppTheme.body(
                                          size: 13,
                                          color: AppColors.textGray,
                                        ),
                                        filled: true,
                                        fillColor: AppColors.white,
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          borderSide: const BorderSide(
                                            color: Color(0xFFE2EBF3),
                                          ),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          borderSide: const BorderSide(
                                            color: Color(0xFFE2EBF3),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    PremiumButton(
                                      label: type == 'exchange'
                                          ? s.submitExchangeRequest
                                          : s.submitRefundRequest,
                                      expanded: true,
                                      showArrow: false,
                                      isLoading: _submitting,
                                      onPressed:
                                          _submitting ? null : _submit,
                                    ),
                                  ],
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

class _ReturnLineTile extends StatelessWidget {
  const _ReturnLineTile({
    required this.line,
    required this.selected,
    required this.onToggle,
    required this.formatPrice,
  });

  final ReturnLineOption line;
  final bool selected;
  final VoidCallback onToggle;
  final String Function(int) formatPrice;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppColors.primaryPurple
                  : const Color(0xFFE2EBF3),
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: AppColors.primaryPurple,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.name,
                      style: AppTheme.body(
                        size: 13.5,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '₹${formatPrice(line.lineTotal)} · qty ${line.quantity}',
                      style: AppTheme.body(
                        size: 12,
                        color: AppColors.textGray,
                      ),
                    ),
                    Text(
                      line.exchangeAvailable
                          ? s.exchangePossibleForItem
                          : s.refundOnlyForItem,
                      style: AppTheme.body(
                        size: 11.5,
                        color: AppColors.primaryPurple,
                        weight: FontWeight.w600,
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

class _ExchangeChoiceTile extends StatelessWidget {
  const _ExchangeChoiceTile({
    required this.candidate,
    required this.selected,
    required this.onTap,
    required this.formatPrice,
  });

  final ReturnExchangeCandidate candidate;
  final bool selected;
  final VoidCallback onTap;
  final String Function(int) formatPrice;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primaryPurple
                  : const Color(0xFFE2EBF3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: AppColors.primaryPurple,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${candidate.name} · ₹${formatPrice(candidate.price)}',
                  style: AppTheme.body(
                    size: 13,
                    weight: FontWeight.w700,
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
