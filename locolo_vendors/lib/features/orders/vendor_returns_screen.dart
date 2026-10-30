import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../profile/widgets/profile_shared_widgets.dart';
import 'vendor_return_service.dart';

class VendorReturnsScreen extends StatefulWidget {
  const VendorReturnsScreen({super.key});

  @override
  State<VendorReturnsScreen> createState() => _VendorReturnsScreenState();
}

class _VendorReturnsScreenState extends State<VendorReturnsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _service = VendorReturnService();
  List<VendorReturnRequest> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _load();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _items.isEmpty;
      _error = null;
    });
    try {
      final items = await _service.fetchReturns();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Failed to load return requests';
      });
    }
  }

  String _statusLabel(String status) {
    return switch (status) {
      'requested' => 'Waiting admin',
      'approved' => 'Choose return / exchange',
      'return_pay_pending' => 'Pay to Lane Cart',
      'return_pay_review' => 'UTR under review',
      'refunded' => 'Returned (closed)',
      'exchange_awaiting_receive' => 'Mark product received',
      'exchange_received' => 'Mark product sent',
      'exchange_sent' => 'Waiting delivery',
      'exchanged' => 'Exchanged (closed)',
      'rejected' => 'Rejected',
      'cancelled' => 'Cancelled',
      _ => status,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            ProfileSubScreenHeader(title: 'Returns & exchanges'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Customer delivery ke 30 minute ke andar sirf damaged product pe request karta hai. Admin approve ke baad aap Return ya Exchange complete karo.',
                style: AppTheme.body(size: 12).copyWith(
                  color: AppColors.textGray,
                  height: 1.4,
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryPurple,
                      ),
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, style: AppTheme.body(size: 14)),
                                const SizedBox(height: 12),
                                TextButton(onPressed: _load, child: Text(s.retry)),
                              ],
                            ),
                          ),
                        )
                      : _items.isEmpty
                          ? Center(
                              child: Text(
                                'No return / exchange requests yet',
                                style: AppTheme.body(size: 14),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                itemCount: _items.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = _items[index];
                                  return StaggeredEntrance(
                                    controller: _entranceController,
                                    index: index,
                                    child: Material(
                                      color: AppColors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(18),
                                        onTap: () async {
                                          await Navigator.of(context).push(
                                            SmoothPageRoute(
                                              page: VendorReturnDetailScreen(
                                                request: item,
                                              ),
                                            ),
                                          );
                                          if (mounted) _load();
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            border: Border.all(
                                              color: AppColors.borderGray,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      item.requestNumber,
                                                      style: AppTheme.body(
                                                        size: 15,
                                                        weight: FontWeight.w700,
                                                        color: AppColors
                                                            .primaryPurple,
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    '₹${item.refundAmountInr}',
                                                    style: AppTheme.number(
                                                      size: 14,
                                                      weight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'Order ${item.orderNumber} · ${item.customerName}',
                                                style: AppTheme.body(
                                                  size: 12.5,
                                                  color: AppColors.textGray,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                _statusLabel(item.status),
                                                style: AppTheme.body(
                                                  size: 12.5,
                                                  weight: FontWeight.w700,
                                                  color: AppColors.neonPurple,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class VendorReturnDetailScreen extends StatefulWidget {
  const VendorReturnDetailScreen({super.key, required this.request});

  final VendorReturnRequest request;

  @override
  State<VendorReturnDetailScreen> createState() =>
      _VendorReturnDetailScreenState();
}

class _VendorReturnDetailScreenState extends State<VendorReturnDetailScreen> {
  final _service = VendorReturnService();
  final _utrController = TextEditingController();
  late VendorReturnRequest _request;
  VendorReturnPaymentPreview? _preview;
  bool _busy = false;
  bool _loadingPreview = false;

  @override
  void initState() {
    super.initState();
    _request = widget.request;
    if (_request.needsPay) {
      _loadPreview();
    }
    if (_request.returnPayment.utr.isNotEmpty) {
      _utrController.text = _request.returnPayment.utr;
    }
  }

  @override
  void dispose() {
    _utrController.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    setState(() => _loadingPreview = true);
    try {
      final preview = await _service.fetchPaymentPreview(_request.id);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _loadingPreview = false;
        if (preview.utr.isNotEmpty) {
          _utrController.text = preview.utr;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _loadingPreview = false);
      _snack(error.message, error: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPreview = false);
    }
  }

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? const Color(0xFFE53935) : AppColors.primaryPurple,
        content: Text(
          message,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  Future<void> _choose(String choice) async {
    setState(() => _busy = true);
    try {
      final updated = await _service.choosePath(
        id: _request.id,
        choice: choice,
      );
      if (!mounted) return;
      setState(() {
        _request = updated;
        _busy = false;
      });
      if (updated.needsPay) {
        await _loadPreview();
      }
      _snack(choice == 'exchange'
          ? 'Exchange selected — mark product when received'
          : 'Return selected — pay Lane Cart UPI');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(error.message, error: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('Could not update request', error: true);
    }
  }

  Future<void> _submitUtr() async {
    final utr = _utrController.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{8,40}$').hasMatch(utr)) {
      _snack('Enter valid UTR (8–40 letters/numbers)', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final updated = await _service.submitUtr(id: _request.id, utr: utr);
      if (!mounted) return;
      setState(() {
        _request = updated;
        _busy = false;
      });
      _snack('UTR submitted — waiting admin verification');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(error.message, error: true);
    }
  }

  Future<void> _exchangeStep(String step) async {
    setState(() => _busy = true);
    try {
      final updated = await _service.markExchangeStep(
        id: _request.id,
        step: step,
      );
      if (!mounted) return;
      setState(() {
        _request = updated;
        _busy = false;
      });
      _snack(step == 'received'
          ? 'Product received marked'
          : 'Product sent — admin will mark delivered');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(error.message, error: true);
    }
  }

  Future<void> _openUpi() async {
    final payload = _preview?.upiQrPayload ?? '';
    if (payload.isEmpty) return;
    final uri = Uri.parse(payload);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            ProfileSubScreenHeader(title: _request.requestNumber),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  24 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                children: [
                  Text(
                    'Order ${_request.orderNumber}',
                    style: AppTheme.body(
                      size: 15,
                      weight: FontWeight.w700,
                      color: AppColors.primaryPurple,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_request.customerName} · ${_request.customerMobile}',
                    style: AppTheme.body(size: 13, color: AppColors.textGray),
                  ),
                  if (_request.reasonNote.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Note: ${_request.reasonNote}',
                      style: AppTheme.body(size: 13),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ..._request.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        '${item.name} × ${item.quantity} · ₹${item.lineTotal}',
                        style: AppTheme.body(size: 13.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Amount: ₹${_request.refundAmountInr}',
                    style: AppTheme.number(size: 16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 18),
                  if (_request.needsChoice) ...[
                    Text(
                      'Admin approved. Choose Return or Exchange:',
                      style: AppTheme.body(size: 14, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    PremiumButton(
                      label: 'Return — pay to admin',
                      expanded: true,
                      showArrow: false,
                      isLoading: _busy,
                      onPressed: _busy ? null : () => _choose('return'),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => _choose('exchange'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryPurple,
                          side: const BorderSide(color: AppColors.primaryPurple),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: Text(
                          'Exchange — receive & send product',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(
                            size: 14,
                            weight: FontWeight.w700,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (_request.needsPay) ...[
                    Text(
                      'Pay ₹${_preview?.amountInr ?? _request.refundAmountInr} to Lane Cart (Uzaif UPI), then submit UTR.',
                      style: AppTheme.body(size: 13.5, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    if (_loadingPreview)
                      const Center(child: CircularProgressIndicator())
                    else if (_preview != null) ...[
                      if (_preview!.merchantVpa.isNotEmpty)
                        Text(
                          'UPI: ${_preview!.merchantVpa}',
                          style: AppTheme.body(
                            size: 13,
                            weight: FontWeight.w700,
                          ),
                        ),
                      if (_preview!.upiQrPayload.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Center(
                          child: QrImageView(
                            data: _preview!.upiQrPayload,
                            size: 180,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _openUpi,
                          child: const Text('Open UPI app'),
                        ),
                      ],
                    ],
                    if (_request.returnPayment.failNote.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Payment rejected: ${_request.returnPayment.failNote}',
                        style: AppTheme.body(
                          size: 12.5,
                          color: const Color(0xFFD32F2F),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _utrController,
                      textCapitalization: TextCapitalization.characters,
                      scrollPadding: AppTheme.keyboardScrollPadding,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'UTR / Transaction ID',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    PremiumButton(
                      label: _request.status == 'return_pay_review'
                          ? 'Update UTR'
                          : 'Submit UTR',
                      expanded: true,
                      showArrow: false,
                      isLoading: _busy,
                      onPressed: _busy ? null : _submitUtr,
                    ),
                    if (_request.status == 'return_pay_review') ...[
                      const SizedBox(height: 8),
                      Text(
                        'Waiting for admin to verify payment…',
                        style: AppTheme.body(
                          size: 12.5,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ],
                  if (_request.canMarkReceived) ...[
                    Text(
                      'When the returned product reaches your shop, mark received.',
                      style: AppTheme.body(size: 13.5, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    PremiumButton(
                      label: 'Product received',
                      expanded: true,
                      showArrow: false,
                      isLoading: _busy,
                      onPressed: _busy ? null : () => _exchangeStep('received'),
                    ),
                  ],
                  if (_request.canMarkSent) ...[
                    Text(
                      'After you send the replacement, mark product sent.',
                      style: AppTheme.body(size: 13.5, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    PremiumButton(
                      label: 'Product sent',
                      expanded: true,
                      showArrow: false,
                      isLoading: _busy,
                      onPressed: _busy ? null : () => _exchangeStep('sent'),
                    ),
                  ],
                  if (_request.status == 'exchange_sent') ...[
                    Text(
                      'Waiting for admin to mark product delivered — then this closes.',
                      style: AppTheme.body(size: 13.5, height: 1.4),
                    ),
                  ],
                  if (_request.isClosed) ...[
                    Text(
                      _request.status == 'refunded'
                          ? 'Return closed — payment verified by admin.'
                          : _request.status == 'exchanged'
                              ? 'Exchange closed — product delivered.'
                              : 'Request ${_request.status}.',
                      style: AppTheme.body(
                        size: 13.5,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
