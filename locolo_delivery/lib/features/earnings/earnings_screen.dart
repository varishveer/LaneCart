import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/config/app_refresh.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/session/rider_access_controller.dart';
import '../../core/session/rider_data_refresh.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/shared_cards.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'collection_ledger_screen.dart';
import 'rider_earnings_service.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _access = RiderAccessController.instance;
  final _dataRefresh = RiderDataRefresh.instance;
  final _earningsService = RiderEarningsService();

  RiderCollectionPeriod _today = RiderCollectionPeriod.empty;
  RiderCollectionPeriod _week = RiderCollectionPeriod.empty;
  RiderCollectionPeriod _month = RiderCollectionPeriod.empty;
  RiderCollectionPeriod _lifetime = RiderCollectionPeriod.empty;
  List<RiderCollectedOrder> _todayOrders = const [];
  List<RiderCollectedOrder> _yesterdayOrders = const [];
  List<RiderCollectedOrder> _weekOrders = const [];
  List<RiderCollectedOrder> _monthOrders = const [];
  List<RiderCollectedOrder> _cashHeldOrders = const [];
  List<RiderSettlementRow> _remittanceSettlements = const [];
  List<RiderSettlementRow> _payoutSettlements = const [];
  bool _loading = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..forward();
    _access.addListener(_onAccessChanged);
    _dataRefresh.addListener(_onExternalRefresh);
    _loadEarningsForAccess();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _access.removeListener(_onAccessChanged);
    _dataRefresh.removeListener(_onExternalRefresh);
    _entranceController.dispose();
    super.dispose();
  }

  void _onExternalRefresh() {
    if (!mounted) return;
    _loadEarningsForAccess(silent: true);
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    if (!_access.isLive) return;
    _refreshTimer = Timer.periodic(AppRefresh.interval, (_) {
      if (!_access.isLive || !mounted) return;
      _loadEarningsForAccess(silent: true);
    });
  }

  void _onAccessChanged() {
    if (!mounted) return;
    _loadEarningsForAccess();
    if (_access.isLive) {
      _startAutoRefresh();
    } else {
      _refreshTimer?.cancel();
    }
  }

  Future<void> _loadEarningsForAccess({bool silent = false}) async {
    if (!_access.isLive) {
      if (!mounted) return;
      setState(() {
        _today = RiderCollectionPeriod.empty;
        _week = RiderCollectionPeriod.empty;
        _month = RiderCollectionPeriod.empty;
        _lifetime = RiderCollectionPeriod.empty;
        _todayOrders = const [];
        _yesterdayOrders = const [];
        _weekOrders = const [];
        _monthOrders = const [];
        _cashHeldOrders = const [];
        _remittanceSettlements = const [];
        _payoutSettlements = const [];
      });
      return;
    }

    if (!silent) setState(() => _loading = true);
    try {
      final snap = await _earningsService.fetchEarnings();
      if (!mounted) return;
      setState(() {
        _today = snap.today;
        _week = snap.week;
        _month = snap.month;
        _lifetime = snap.lifetime;
        _todayOrders = snap.todayOrders;
        _yesterdayOrders = snap.yesterdayOrders;
        _weekOrders = snap.weekOrders;
        _monthOrders = snap.monthOrders;
        _cashHeldOrders = snap.cashHeldOrders;
        _remittanceSettlements = snap.remittanceSettlements;
        _payoutSettlements = snap.payoutSettlements;
      });
    } catch (_) {
      // Keep last good snapshot on soft refresh failures.
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  String _rupees(int amount) {
    final text = amount.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final reverseIndex = text.length - i;
      buffer.write(text[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write(',');
      }
    }
    return '₹${buffer.toString()}';
  }

  String _methodLabel(String method) {
    final s = context.s;
    switch (method) {
      case 'cash':
        return s.cash;
      case 'upi':
        return s.upi;
      default:
        return s.collected;
    }
  }

  void _openLedger({
    required CollectionLedgerKind kind,
    required String title,
    required String summaryValue,
    required List<String> summaryLines,
    List<RiderCollectedOrder> orders = const [],
    List<RiderSettlementRow> settlements = const [],
    List<RiderSettlementRow> extraSettlements = const [],
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CollectionLedgerScreen(
          kind: kind,
          title: title,
          summaryValue: summaryValue,
          summaryLines: summaryLines,
          orders: orders,
          settlements: settlements,
          extraSettlements: extraSettlements,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final isPreview = _access.isPreview;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        StaggeredEntrance(
          controller: _entranceController,
          index: 0,
          child: ScreenHeaderCard(
            title: s.collections,
            icon: Icons.payments_rounded,
          ),
        ),
        if (isPreview) ...[
          const SizedBox(height: 14),
          StaggeredEntrance(
            controller: _entranceController,
            index: 0,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6E8),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE8C98A)),
              ),
              child: Text(
                s.previewModeCollections,
                style: AppTheme.body(
                  size: 13,
                  color: const Color(0xFF7A5410),
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        StaggeredEntrance(
          controller: _entranceController,
          index: 1,
          child: GradientHeroCard(
            icon: Icons.account_balance_wallet_rounded,
            label: s.todaysCollections,
            value: _loading ? '…' : _rupees(_today.moneyCollected),
            subtitle: isPreview
                ? s.noDeliveriesYet
                : _loading
                    ? s.loading
                    : '${_today.ordersCount} orders · ${s.cash} ${_rupees(_today.cashCollected)} · ${s.upi} ${_rupees(_today.upiCollected)}',
          ),
        ),
        const SizedBox(height: 10),
        Text(
          s.tapForRecords,
          style: AppTheme.body(size: 12, color: AppColors.textGray),
        ),
        const SizedBox(height: 10),
        StaggeredEntrance(
          controller: _entranceController,
          index: 2,
          child: Row(
            children: [
              Expanded(
                child: MiniStatCard(
                  icon: Icons.payments_outlined,
                  label: s.cashHeldDue,
                  value: _loading ? '…' : _rupees(_lifetime.pendingDue),
                  onTap: isPreview
                      ? null
                      : () => _openLedger(
                            kind: CollectionLedgerKind.cashHeld,
                            title: s.cashHeldDue,
                            summaryValue: _rupees(_lifetime.pendingDue),
                            summaryLines: [
                              '${s.cash} ${_rupees(_lifetime.cashCollected)}',
                              '${s.remittedToLaneCart} ${_rupees(_lifetime.moneyRemitted)}',
                            ],
                            orders: _cashHeldOrders,
                            extraSettlements: _remittanceSettlements,
                          ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MiniStatCard(
                  icon: Icons.south_west_rounded,
                  label: s.paidByLaneCart,
                  value: _loading ? '…' : _rupees(_lifetime.moneyPaid),
                  accent: AppColors.neonPurple,
                  softAccent: const Color(0xFFE8F9FF),
                  onTap: isPreview
                      ? null
                      : () => _openLedger(
                            kind: CollectionLedgerKind.payouts,
                            title: s.paidByLaneCart,
                            summaryValue: _rupees(_lifetime.moneyPaid),
                            summaryLines: [
                              '${_payoutSettlements.length} ${s.settlements.toLowerCase()}',
                            ],
                            settlements: _payoutSettlements,
                          ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        StaggeredEntrance(
          controller: _entranceController,
          index: 3,
          child: Row(
            children: [
              Expanded(
                child: MiniStatCard(
                  icon: Icons.calendar_month_rounded,
                  label: s.weekCollected,
                  value: _loading ? '…' : _rupees(_week.moneyCollected),
                  onTap: isPreview
                      ? null
                      : () => _openLedger(
                            kind: CollectionLedgerKind.week,
                            title: s.weekCollected,
                            summaryValue: _rupees(_week.moneyCollected),
                            summaryLines: [
                              '${_week.ordersCount} orders',
                              '${s.cash} ${_rupees(_week.cashCollected)} · ${s.upi} ${_rupees(_week.upiCollected)}',
                            ],
                            orders: _weekOrders,
                          ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MiniStatCard(
                  icon: Icons.trending_up_rounded,
                  label: s.monthCollected,
                  value: _loading ? '…' : _rupees(_month.moneyCollected),
                  accent: AppColors.neonPurple,
                  softAccent: const Color(0xFFE8F9FF),
                  onTap: isPreview
                      ? null
                      : () => _openLedger(
                            kind: CollectionLedgerKind.month,
                            title: s.monthCollected,
                            summaryValue: _rupees(_month.moneyCollected),
                            summaryLines: [
                              '${_month.ordersCount} orders',
                              '${s.cash} ${_rupees(_month.cashCollected)} · ${s.upi} ${_rupees(_month.upiCollected)}',
                            ],
                            orders: _monthOrders,
                          ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        StaggeredEntrance(
          controller: _entranceController,
          index: 4,
          child: SectionTitle(
            title: s.collectedOrders,
            subtitle: s.collectedOrdersSub,
          ),
        ),
        const SizedBox(height: 12),
        StaggeredEntrance(
          controller: _entranceController,
          index: 5,
          child: _DaySection(
            title: s.today,
            orders: _todayOrders,
            formatAmount: _rupees,
            methodLabel: _methodLabel,
          ),
        ),
        const SizedBox(height: 12),
        StaggeredEntrance(
          controller: _entranceController,
          index: 6,
          child: _DaySection(
            title: s.yesterday,
            orders: _yesterdayOrders,
            formatAmount: _rupees,
            methodLabel: _methodLabel,
          ),
        ),
      ],
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.title,
    required this.orders,
    required this.formatAmount,
    required this.methodLabel,
  });

  final String title;
  final List<RiderCollectedOrder> orders;
  final String Function(int) formatAmount;
  final String Function(String) methodLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            title,
            style: AppTheme.body(
              size: 11,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
        ),
        if (orders.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.primaryPurple.withValues(alpha: 0.08),
              ),
            ),
            child: Text(
              context.s.noCollectedOrders,
              textAlign: TextAlign.center,
              style: AppTheme.body(size: 13, color: AppColors.textGray),
            ),
          )
        else
          ...List.generate(orders.length, (index) {
            final row = orders[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == orders.length - 1 ? 0 : 10,
              ),
              child: _OrderTile(
                orderId: row.orderId,
                method: methodLabel(row.method),
                amountLabel: formatAmount(row.amount),
                customerName: row.customerName,
              ),
            );
          }),
      ],
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({
    required this.orderId,
    required this.method,
    required this.amountLabel,
    this.customerName = '',
  });

  final String orderId;
  final String method;
  final String amountLabel;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orderId,
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (customerName.trim().isNotEmpty) customerName.trim(),
                    method,
                  ].join(' · '),
                  style: AppTheme.body(size: 12, color: AppColors.textGray),
                ),
              ],
            ),
          ),
          Text(
            amountLabel,
            style: AppTheme.body(
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primaryPurple,
            ),
          ),
        ],
      ),
    );
  }
}
