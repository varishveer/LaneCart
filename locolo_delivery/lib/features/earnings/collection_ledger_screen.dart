import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_back_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import 'rider_earnings_service.dart';

enum CollectionLedgerKind {
  cashHeld,
  payouts,
  week,
  month,
}

class CollectionLedgerScreen extends StatefulWidget {
  const CollectionLedgerScreen({
    super.key,
    required this.kind,
    required this.title,
    required this.summaryValue,
    required this.summaryLines,
    this.orders = const [],
    this.settlements = const [],
    this.extraSettlements = const [],
  });

  final CollectionLedgerKind kind;
  final String title;
  final String summaryValue;
  final List<String> summaryLines;
  final List<RiderCollectedOrder> orders;
  final List<RiderSettlementRow> settlements;
  /// For cash-held: remittance rows shown under a second section.
  final List<RiderSettlementRow> extraSettlements;

  @override
  State<CollectionLedgerScreen> createState() => _CollectionLedgerScreenState();
}

class _CollectionLedgerScreenState extends State<CollectionLedgerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  String _formatWhen(DateTime? at) {
    if (at == null) return '—';
    final local = at.toLocal();
    final d =
        '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
    final t =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return '$d · $t';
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

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final hasOrders = widget.orders.isNotEmpty;
    final hasSettlements = widget.settlements.isNotEmpty;
    final hasExtra = widget.extraSettlements.isNotEmpty;
    final empty = !hasOrders && !hasSettlements && !hasExtra;

    return Scaffold(
      backgroundColor: AppColors.shellBg,
      body: SafeArea(
        child: Column(
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  border: Border(
                    bottom: BorderSide(color: AppColors.borderGray, width: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    const PremiumBackButton(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: AppTheme.headingSerif(
                          size: 20,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: 1,
                    child: Container(
                      width: double.infinity,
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: AppTheme.body(
                              size: 13,
                              color: AppColors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          const SizedBox(height: 6),
                          AppTheme.numberText(
                            widget.summaryValue,
                            size: 30,
                            color: AppColors.white,
                          ),
                          if (widget.summaryLines.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            for (final line in widget.summaryLines)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Text(
                                  line,
                                  style: AppTheme.body(
                                    size: 12,
                                    color: AppColors.yellow,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (empty)
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 2,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 28,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.primaryPurple.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Text(
                          s.noTxnRecords,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(
                            size: 13,
                            color: AppColors.textGray,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    if (hasOrders) ...[
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 2,
                        child: Text(
                          widget.kind == CollectionLedgerKind.cashHeld
                              ? s.cashCollectionsLedger
                              : s.orderTxnLedger,
                          style: AppTheme.body(
                            size: 12,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(widget.orders.length, (index) {
                        final row = widget.orders[index];
                        return StaggeredEntrance(
                          controller: _entranceController,
                          index: 3 + index,
                          child: Padding(
                            padding: EdgeInsets.only(
                              bottom: index == widget.orders.length - 1 ? 0 : 10,
                            ),
                            child: _TxnTile(
                              title: row.orderId,
                              subtitle: [
                                if (row.customerName.trim().isNotEmpty)
                                  row.customerName.trim(),
                                _methodLabel(row.method),
                                _formatWhen(row.deliveredAt),
                              ].join(' · '),
                              amount: _rupees(row.amount),
                              amountColor: AppColors.primaryPurple,
                            ),
                          ),
                        );
                      }),
                    ],
                    if (hasSettlements) ...[
                      if (hasOrders) const SizedBox(height: 18),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 40,
                        child: Text(
                          widget.kind == CollectionLedgerKind.payouts
                              ? s.payoutTxnLedger
                              : s.settlementTxnLedger,
                          style: AppTheme.body(
                            size: 12,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(widget.settlements.length, (index) {
                        final row = widget.settlements[index];
                        final isRemit = row.type == 'remittance';
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom:
                                index == widget.settlements.length - 1 ? 0 : 10,
                          ),
                          child: _TxnTile(
                            title: isRemit
                                ? s.paidToLaneCart
                                : s.receivedFromLaneCart,
                            subtitle: [
                              if (row.note.trim().isNotEmpty) row.note.trim(),
                              _formatWhen(row.settledAt),
                            ].where((e) => e.isNotEmpty).join(' · '),
                            amount: _rupees(row.amount),
                            amountColor: isRemit
                                ? const Color(0xFFB45309)
                                : AppColors.primaryPurple,
                          ),
                        );
                      }),
                    ],
                    if (hasExtra) ...[
                      const SizedBox(height: 18),
                      Text(
                        s.remittedToLaneCart,
                        style: AppTheme.body(
                          size: 12,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(widget.extraSettlements.length, (index) {
                        final row = widget.extraSettlements[index];
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: index ==
                                    widget.extraSettlements.length - 1
                                ? 0
                                : 10,
                          ),
                          child: _TxnTile(
                            title: s.paidToLaneCart,
                            subtitle: [
                              if (row.note.trim().isNotEmpty) row.note.trim(),
                              _formatWhen(row.settledAt),
                            ].where((e) => e.isNotEmpty).join(' · '),
                            amount: _rupees(row.amount),
                            amountColor: const Color(0xFFB45309),
                          ),
                        );
                      }),
                    ],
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

class _TxnTile extends StatelessWidget {
  const _TxnTile({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.amountColor,
  });

  final String title;
  final String subtitle;
  final String amount;
  final Color amountColor;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.body(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                if (subtitle.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: AppTheme.body(size: 12, color: AppColors.textGray),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            amount,
            style: AppTheme.body(
              size: 14,
              weight: FontWeight.w700,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }
}
