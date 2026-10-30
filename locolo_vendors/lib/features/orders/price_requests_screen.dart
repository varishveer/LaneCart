import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../profile/widgets/profile_shared_widgets.dart';
import 'price_request_service.dart';

class PriceRequestsScreen extends StatefulWidget {
  const PriceRequestsScreen({super.key});

  @override
  State<PriceRequestsScreen> createState() => _PriceRequestsScreenState();
}

class _PriceRequestsScreenState extends State<PriceRequestsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _service = PriceRequestService();
  List<PriceRequestItem> _items = [];
  bool _loading = true;
  String? _error;
  String? _updatingId;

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
      final items = await _service.fetchRequests();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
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
        _error = AppStrings(LocaleController.instance.language).failedLoadPriceRequests;
      });
    }
  }

  Future<void> _respond(PriceRequestItem item, String status) async {
    setState(() => _updatingId = item.id);
    try {
      final updated = await _service.updateStatus(
        requestId: item.id,
        status: status,
      );
      if (!mounted) return;
      setState(() {
        _items = _items
            .map((row) => row.id == updated.id ? updated : row)
            .toList();
        _updatingId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          content: Text(
            status == 'accepted' ? context.s.offerAccepted : context.s.offerRejected,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _updatingId = null);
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
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final pending = _items.where((e) => e.isPending).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: ProfileSubScreenHeader(title: s.priceRequests),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryPurple,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: Text(
                        pending == 0
                            ? s.customerOffersSubtitle
                            : s.pendingOffers(pending),
                        style: AppTheme.body(size: 13),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.only(top: 40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Column(
                          children: [
                            Text(_error!, style: AppTheme.body(size: 13)),
                            TextButton(
                              onPressed: _load,
                              child: Text(s.retry),
                            ),
                          ],
                        ),
                      )
                    else if (_items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Text(
                          s.priceRequestsEmpty,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(size: 13.5, height: 1.4),
                        ),
                      )
                    else
                      ..._items.asMap().entries.map((entry) {
                        final index = entry.key;
                        final item = entry.value;
                        return StaggeredEntrance(
                          controller: _entranceController,
                          index: 2 + index,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PriceRequestCard(
                              item: item,
                              busy: _updatingId == item.id,
                              onAccept: () => _respond(item, 'accepted'),
                              onReject: () => _respond(item, 'rejected'),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRequestCard extends StatelessWidget {
  const _PriceRequestCard({
    required this.item,
    required this.busy,
    required this.onAccept,
    required this.onReject,
  });

  final PriceRequestItem item;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final diff = item.requestedPrice - item.listedPrice;
    final statusColor = switch (item.status) {
      'accepted' => const Color(0xFF2E7D32),
      'rejected' => const Color(0xFFE53935),
      _ => AppColors.goldBrown,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.requestNumber,
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.status.toUpperCase(),
                  style: AppTheme.body(
                    size: 10,
                    color: statusColor,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.productName,
            style: AppTheme.body(
              size: 15,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${item.customerName}'
            '${item.customerMobile.isNotEmpty ? ' · ${item.customerMobile}' : ''}',
            style: AppTheme.body(size: 12),
          ),
          const SizedBox(height: 10),
          Text(
            s.listedToOffer(
              item.listedPrice,
              item.requestedPrice,
              diff == 0 ? '' : ' (${diff > 0 ? '+' : ''}$diff)',
            ),
            style: AppTheme.body(
              size: 13.5,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
          Text(
            s.qtyMarket(item.quantity, item.market),
            style: AppTheme.body(size: 12),
          ),
          if (item.isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onReject,
                    child: Text(s.reject),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : onAccept,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryPurple,
                    ),
                    child: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(s.accept),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
