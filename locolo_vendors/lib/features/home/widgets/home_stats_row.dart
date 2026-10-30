import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

class HomeStatsRow extends StatelessWidget {
  const HomeStatsRow({
    super.key,
    required this.totalOrders,
    required this.monthlySales,
  });

  final int totalOrders;
  final num monthlySales;

  String get _ordersLabel {
    final value = totalOrders;
    if (value >= 1000) {
      final formatted = (value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1);
      return '${formatted}k'.replaceAll('.0k', 'k');
    }
    return _withCommas(value);
  }

  String get _salesLabel {
    final value = monthlySales.round();
    return '₹${_withCommas(value)}';
  }

  String _withCommas(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final reverseIndex = text.length - i;
      buffer.write(text[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write(',');
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.receipt_long_rounded,
            accent: AppColors.primaryPurple,
            softAccent: AppColors.lavender,
            label: s.totalOrders,
            value: _ordersLabel,
            caption: s.allTime,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.payments_rounded,
            accent: AppColors.neonPurple,
            softAccent: const Color(0xFFF0E8FF),
            label: s.monthlySales,
            value: _salesLabel,
            caption: s.thisMonth,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.accent,
    required this.softAccent,
    required this.label,
    required this.value,
    required this.caption,
  });

  final IconData icon;
  final Color accent;
  final Color softAccent;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.1),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [softAccent, accent.withValues(alpha: 0.14)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 20, color: accent),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: softAccent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  caption,
                  style: AppTheme.body(
                    size: 9,
                    color: accent,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            label,
            style: AppTheme.body(
              size: 12,
              color: AppColors.textGray,
              weight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          AppTheme.numberText(
            value,
            size: 24,
            color: AppColors.primaryPurple,
          ),
        ],
      ),
    );
  }
}
