import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../orders/models/order_models.dart';
import 'profile_service.dart';
import 'widgets/profile_shared_widgets.dart';

enum _SalesFilter { all, thisMonth, lastMonth, thisYear }

class TotalSalesScreen extends StatefulWidget {
  const TotalSalesScreen({super.key});

  @override
  State<TotalSalesScreen> createState() => _TotalSalesScreenState();
}

class _TotalSalesScreenState extends State<TotalSalesScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _profileService = ProfileService();
  _SalesFilter _selectedFilter = _SalesFilter.all;
  bool _loading = true;
  List<MonthlySaleRecord> _allMonthlySales = [];
  int _totalSales = 0;

  static const _filters = _SalesFilter.values;

  List<MonthlySaleRecord> get _filteredSales {
    return switch (_selectedFilter) {
      _SalesFilter.thisMonth when _allMonthlySales.isNotEmpty => [
          _allMonthlySales.first,
        ],
      _SalesFilter.lastMonth when _allMonthlySales.length > 1 => [
          _allMonthlySales[1],
        ],
      _SalesFilter.thisYear => _allMonthlySales.take(3).toList(),
      _ => _allMonthlySales,
    };
  }

  int get _thisMonthSales =>
      _allMonthlySales.isNotEmpty ? _allMonthlySales.first.amount : 0;

  int get _lastMonthSales =>
      _allMonthlySales.length > 1 ? _allMonthlySales[1].amount : 0;

  int get _totalOrders =>
      _allMonthlySales.fold(0, (sum, record) => sum + record.orderCount);

  String _filterLabel(AppStrings s, _SalesFilter filter) => switch (filter) {
        _SalesFilter.all => s.filterAll,
        _SalesFilter.thisMonth => s.thisMonth,
        _SalesFilter.lastMonth => s.lastMonth,
        _SalesFilter.thisYear => s.thisYear,
      };

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() => _loading = true);
    try {
      final payload = await _profileService.fetchSales();
      if (!mounted) return;
      setState(() {
        _allMonthlySales = payload.monthlySales;
        _totalSales = payload.monthlySales.fold(
          0,
          (sum, row) => sum + row.amount,
        );
        _loading = false;
      });
    } on ApiException {
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF7F7F9),
        body: SafeArea(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primaryPurple),
          ),
        ),
      );
    }

    final s = context.s;
    final sales = _filteredSales;
    final filterLabels = _filters.map((f) => _filterLabel(s, f)).toList();
    final selectedLabel = _filterLabel(s, _selectedFilter);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: ProfileSubScreenHeader(title: s.totalSales),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryPurple,
                onRefresh: _loadSales,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  children: [
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: ProfileHeroCard(
                        icon: Icons.payments_rounded,
                        label: s.lifetimeSales,
                        value: '₹${_formatCompactSales(_totalSales)}',
                        subtitle: s.totalRevenueSubtitle(
                          formatOrderPrice(_totalSales),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 2,
                      child: Row(
                        children: [
                          Expanded(
                            child: ProfileMiniStatCard(
                              icon: Icons.calendar_today_rounded,
                              label: s.thisMonth,
                              value: '₹${formatOrderPrice(_thisMonthSales)}',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ProfileMiniStatCard(
                              icon: Icons.history_rounded,
                              label: s.lastMonth,
                              value: '₹${formatOrderPrice(_lastMonthSales)}',
                              accent: AppColors.neonPurple,
                              softAccent: const Color(0xFFF0E8FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 3,
                      child: ProfileMiniStatCard(
                        icon: Icons.receipt_long_rounded,
                        label: s.ordersCompleted,
                        value: '$_totalOrders',
                      ),
                    ),
                    const SizedBox(height: 16),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 4,
                      child: ProfileFilterChips(
                        filters: filterLabels,
                        selected: selectedLabel,
                        onSelected: (filter) {
                          final index = filterLabels.indexOf(filter);
                          if (index >= 0) {
                            setState(() => _selectedFilter = _filters[index]);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 5,
                      child: ProfileSectionTitle(title: s.monthlyBreakdown),
                    ),
                    const SizedBox(height: 12),
                    if (sales.isEmpty)
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 6,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color:
                                  AppColors.primaryPurple.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              s.noSalesInPeriod,
                              style: AppTheme.body(
                                size: 14,
                                color: AppColors.textGray,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      ...sales.asMap().entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: StaggeredEntrance(
                            controller: _entranceController,
                            index: 6 + (entry.key % 3),
                            child: ProfileListTile(
                              icon: Icons.payments_outlined,
                              title: entry.value.monthLabel,
                              subtitle: s.ordersCompletedCount(
                                entry.value.orderCount,
                              ),
                              trailing:
                                  '₹${formatOrderPrice(entry.value.amount)}',
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatCompactSales(int amount) {
    if (amount >= 100000) {
      final lakhs = amount / 100000;
      final formatted = lakhs == lakhs.roundToDouble()
          ? lakhs.toStringAsFixed(0)
          : lakhs.toStringAsFixed(1);
      return '${formatted}L';
    }
    return formatOrderPrice(amount);
  }
}
