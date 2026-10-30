import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/maps_launcher.dart';

import '../../core/config/app_refresh.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/session/rider_access_controller.dart';
import '../../core/session/rider_data_refresh.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/shared_cards.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../home/cart_delivery_service.dart';
import '../home/models/delivery_order.dart';
import 'rider_returns_service.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _access = RiderAccessController.instance;
  final _dataRefresh = RiderDataRefresh.instance;
  final _cartDelivery = CartDeliveryService();
  final _returns = RiderReturnsService();

  List<DeliveryOrder> _orders = const [];
  List<RiderReturnJob> _returnJobs = const [];
  bool _loading = false;
  bool _loadingReturns = false;
  int _tab = 0; // 0 history, 1 returns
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
    _loadOrders();
    _loadReturns();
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
    _loadOrders(silent: true);
    _loadReturns(silent: true);
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    if (!_access.isLive) return;
    _refreshTimer = Timer.periodic(AppRefresh.interval, (_) {
      if (!_access.isLive || !mounted) return;
      _loadOrders(silent: true);
      _loadReturns(silent: true);
    });
  }

  void _onAccessChanged() {
    if (!mounted) return;
    _loadOrders();
    _loadReturns();
    if (_access.isLive) {
      _startAutoRefresh();
    } else {
      _refreshTimer?.cancel();
    }
  }

  Future<void> _loadOrders({bool silent = false}) async {
    if (!_access.isLive) {
      if (!mounted) return;
      setState(() {
        _orders = const [];
        _loading = false;
      });
      return;
    }

    if (!silent) setState(() => _loading = true);
    try {
      final orders = await _cartDelivery.fetchHistory(months: 3);
      if (!mounted) return;
      setState(() => _orders = orders);
    } catch (_) {
      if (!mounted) return;
      setState(() => _orders = const []);
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  Future<void> _loadReturns({bool silent = false}) async {
    if (!_access.isLive) {
      if (!mounted) return;
      setState(() {
        _returnJobs = const [];
        _loadingReturns = false;
      });
      return;
    }
    if (!silent) setState(() => _loadingReturns = true);
    try {
      final jobs = await _returns.fetchJobs();
      if (!mounted) return;
      setState(() => _returnJobs = jobs);
    } catch (_) {
      if (!mounted) return;
      setState(() => _returnJobs = const []);
    } finally {
      if (mounted && !silent) setState(() => _loadingReturns = false);
    }
  }

  Future<void> _openDetails(DeliveryOrder order) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (context) => _OrderDetailsSheet(order: order),
    );
  }

  Future<void> _runReturnAction(RiderReturnJob job) async {
    final action = job.riderAction;
    if (action == null || action.key.isEmpty) return;
    try {
      await _returns.advance(requestId: job.id, action: action.key);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(action.label),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
      await _loadReturns();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
        ),
      );
    }
  }

  String _dateLabel(DateTime? date) {
    if (date == null) return '';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${months[date.month - 1]} ${date.year}';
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
            title: s.ordersTitle,
            icon: Icons.receipt_long_rounded,
          ),
        ),
        const SizedBox(height: 14),
        StaggeredEntrance(
          controller: _entranceController,
          index: 1,
          child: Row(
            children: [
              Expanded(
                child: _OrdersTabChip(
                  label: s.history,
                  selected: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _OrdersTabChip(
                  label: s.returnsExchange,
                  selected: _tab == 1,
                  onTap: () => setState(() => _tab = 1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_tab == 0) ...[
          StaggeredEntrance(
            controller: _entranceController,
            index: 2,
            child: GradientHeroCard(
              icon: Icons.two_wheeler_rounded,
              label: s.last3Months,
              value: _loading ? '…' : '${_orders.length}',
              subtitle: isPreview
                  ? s.previewModeHome
                  : _loading
                      ? s.loading
                      : s.completedOrders,
            ),
          ),
          const SizedBox(height: 18),
          StaggeredEntrance(
            controller: _entranceController,
            index: 3,
            child: SectionTitle(
              title: s.allRides,
              subtitle: s.allRidesSubtitle,
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_orders.isEmpty)
            _EmptyBox(
              text: isPreview
                  ? context.s.previewModeHome
                  : context.s.noHistoryRides,
            )
          else
            ...List.generate(_orders.length, (index) {
              final order = _orders[index];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == _orders.length - 1 ? 0 : 12,
                ),
                child: _HistoryOrderCard(
                  order: order,
                  dateLabel: _dateLabel(order.completedAt),
                  onViewDetails: () => _openDetails(order),
                ),
              );
            }),
        ] else ...[
          StaggeredEntrance(
            controller: _entranceController,
            index: 2,
            child: SectionTitle(
              title: s.returnsExchange,
              subtitle:
                  'Same status flow as customer / vendor / admin — rider handles pickup & drop',
            ),
          ),
          const SizedBox(height: 12),
          if (_loadingReturns)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_returnJobs.isEmpty)
            _EmptyBox(
              text: isPreview
                  ? context.s.previewModeHome
                  : context.s.noReturnJobs,
            )
          else
            ...List.generate(_returnJobs.length, (index) {
              final job = _returnJobs[index];
              return Padding(
                padding: EdgeInsets.only(
                  bottom: index == _returnJobs.length - 1 ? 0 : 12,
                ),
                child: _ReturnJobCard(
                  job: job,
                  onAction: job.isRiderActionable && job.riderAction != null
                      ? () => _runReturnAction(job)
                      : null,
                ),
              );
            }),
        ],
      ],
    );
  }
}

class _OrdersTabChip extends StatelessWidget {
  const _OrdersTabChip({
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
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primaryPurple
                  : AppColors.primaryPurple.withValues(alpha: 0.12),
            ),
          ),
          child: Text(
            label,
            style: AppTheme.body(
              size: 13,
              color: selected ? AppColors.white : AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTheme.body(size: 14, color: AppColors.textGray),
      ),
    );
  }
}

class _ReturnJobCard extends StatelessWidget {
  const _ReturnJobCard({required this.job, this.onAction});

  final RiderReturnJob job;
  final VoidCallback? onAction;

  Future<void> _call(BuildContext context, String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: digits);
    try {
      await launchUrl(uri);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.couldNotOpenDialer),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openMaps(BuildContext context, String address) async {
    final dest = address.trim();
    if (dest.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.addressNotAvailable),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    try {
      final ok = await MapsLauncher.open(address: dest);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.s.couldNotOpenMaps),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.couldNotOpenMaps),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final customerPhone = job.customerPhone.trim();
    final vendorPhone = job.vendorPhone.trim();
    final customerAddress = job.customerAddress.trim();
    final vendorAddress = job.vendorAddress.trim();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job.requestNumber.isNotEmpty
                      ? job.requestNumber
                      : job.orderNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                job.type == 'refund' ? 'Return' : 'Exchange',
                style: AppTheme.body(
                  size: 11,
                  color: AppColors.neonPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            job.statusLabel,
            style: AppTheme.headingSerif(
              size: 16,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            job.itemsLabel,
            style: AppTheme.body(size: 13, color: AppColors.textGray),
          ),
          const SizedBox(height: 8),
          Text(
            '${s.customer}: ${job.customerName}',
            style: AppTheme.body(size: 12, color: AppColors.textDark),
          ),
          if (customerAddress.isNotEmpty)
            InkWell(
              onTap: () => _openMaps(context, customerAddress),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1.5, right: 4),
                      child: Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        customerAddress,
                        style: AppTheme.body(size: 12, color: AppColors.primaryPurple).copyWith(
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.primaryPurple.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (vendorAddress.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '${s.vendor}: $vendorAddress',
              style: AppTheme.body(size: 12, color: AppColors.textGray),
            ),
          ],
          if (job.riderAction != null) ...[
            const SizedBox(height: 8),
            Text(
              job.riderAction!.hint,
              style: AppTheme.body(
                size: 12,
                color: AppColors.primaryPurple,
                weight: FontWeight.w600,
              ),
            ),
          ],
          if (customerPhone.isNotEmpty ||
              vendorPhone.isNotEmpty ||
              customerAddress.isNotEmpty ||
              vendorAddress.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (customerPhone.isNotEmpty)
                  PremiumButton(
                    label: '${s.customer} · ${s.tapToCall}',
                    size: PremiumButtonSize.compact,
                    showArrow: false,
                    outlined: true,
                    onPressed: () => _call(context, customerPhone),
                  ),
                if (vendorPhone.isNotEmpty)
                  PremiumButton(
                    label: '${s.vendor} · ${s.tapToCall}',
                    size: PremiumButtonSize.compact,
                    showArrow: false,
                    outlined: true,
                    onPressed: () => _call(context, vendorPhone),
                  ),
                if (customerAddress.isNotEmpty)
                  PremiumButton(
                    label: s.dropShort,
                    size: PremiumButtonSize.compact,
                    showArrow: false,
                    outlined: true,
                    onPressed: () => _openMaps(context, customerAddress),
                  ),
                if (vendorAddress.isNotEmpty)
                  PremiumButton(
                    label: s.pickupShort,
                    size: PremiumButtonSize.compact,
                    showArrow: false,
                    outlined: true,
                    onPressed: () => _openMaps(context, vendorAddress),
                  ),
              ],
            ),
          ],
          if (onAction != null) ...[
            const SizedBox(height: 12),
            PremiumButton(
              label: job.riderAction!.label,
              size: PremiumButtonSize.compact,
              expanded: true,
              showArrow: false,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryOrderCard extends StatelessWidget {
  const _HistoryOrderCard({
    required this.order,
    required this.dateLabel,
    required this.onViewDetails,
  });

  final DeliveryOrder order;
  final String dateLabel;
  final VoidCallback onViewDetails;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, Color(0xFFF3F9FF)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.10),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (dateLabel.isNotEmpty)
                Text(
                  dateLabel,
                  style: AppTheme.body(size: 12, color: AppColors.textGray),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            order.shopName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.headingSerif(
              size: 18,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${order.pickupArea} → ${order.dropArea}',
            style: AppTheme.body(size: 13, color: AppColors.textGray),
          ),
          const SizedBox(height: 4),
          Text(
            order.amountLabel,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          PremiumButton(
            label: context.s.viewDetails,
            size: PremiumButtonSize.compact,
            expanded: true,
            showArrow: true,
            onPressed: onViewDetails,
          ),
        ],
      ),
    );
  }
}

class _OrderDetailsSheet extends StatelessWidget {
  const _OrderDetailsSheet({required this.order});

  final DeliveryOrder order;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final height = MediaQuery.sizeOf(context).height * (5 / 7);
    final vendorPhone =
        order.vendorPhone.trim().isEmpty ? '—' : order.vendorPhone;
    final pickupAddress = order.vendorAddress.trim().isNotEmpty
        ? order.vendorAddress
        : order.pickupArea;
    final dropAddress = order.customerAddress.trim().isNotEmpty
        ? order.customerAddress
        : order.dropArea;

    Future<void> openMaps(String address) async {
      final dest = address.trim();
      if (dest.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.addressNotAvailable),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      final ok = await MapsLauncher.open(address: dest);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.couldNotOpenMaps),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.shellBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderGray,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.orderDetails,
                          style: AppTheme.headingSerif(
                            size: 22,
                            color: AppColors.primaryPurple,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          order.id,
                          style: AppTheme.body(
                            size: 13,
                            color: AppColors.textGray,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textGray,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  _SheetSection(
                    title: s.pickupPoint,
                    child: _PointBlock(
                      icon: Icons.storefront_rounded,
                      title: order.shopName,
                      subtitle: order.vendorAddress,
                      areaLabel: order.pickupArea,
                      mapsLabel: s.openInGoogleMaps,
                      onOpenMaps: pickupAddress.trim().isEmpty
                          ? null
                          : () => openMaps(pickupAddress),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SheetSection(
                    title: s.dropPoint,
                    child: _PointBlock(
                      icon: Icons.home_rounded,
                      title: order.customerName,
                      subtitle: order.customerAddress,
                      areaLabel: order.dropArea,
                      mapsLabel: s.openInGoogleMaps,
                      onOpenMaps: dropAddress.trim().isEmpty
                          ? null
                          : () => openMaps(dropAddress),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SheetSection(
                    title: s.contactInfo,
                    child: Column(
                      children: [
                        _ContactRow(
                          label: s.vendor,
                          name: order.shopName,
                          phone: vendorPhone,
                        ),
                        const SizedBox(height: 10),
                        _ContactRow(
                          label: s.customer,
                          name: order.customerName,
                          phone: order.customerPhone,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SheetSection(
                    title: s.products,
                    child: Column(
                      children: [
                        for (var i = 0; i < order.products.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _ProductRow(item: order.products[i]),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SheetSection(
                    title: s.priceDetails,
                    child: Column(
                      children: [
                        for (final item in order.products)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.name} × ${item.quantity}',
                                    style: AppTheme.body(
                                      size: 13,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                                Text(
                                  item.priceLabel,
                                  style: AppTheme.body(
                                    size: 13,
                                    color: AppColors.textDark,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const Divider(height: 18, color: AppColors.borderGray),
                        Row(
                          children: [
                            Text(
                              context.s.orderTotal,
                              style: AppTheme.body(
                                size: 14,
                                color: AppColors.textDark,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              order.amountLabel,
                              style: AppTheme.body(
                                size: 16,
                                color: AppColors.primaryPurple,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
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

class _SheetSection extends StatelessWidget {
  const _SheetSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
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
            title,
            style: AppTheme.body(
              size: 12,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _PointBlock extends StatelessWidget {
  const _PointBlock({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.areaLabel,
    this.mapsLabel,
    this.onOpenMaps,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String areaLabel;
  final String? mapsLabel;
  final VoidCallback? onOpenMaps;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.lavender,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: AppColors.primaryPurple),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (areaLabel.isNotEmpty) ...[
                Text(
                  areaLabel,
                  style: AppTheme.body(
                    size: 11,
                    color: AppColors.neonPurple,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  size: 15,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: onOpenMaps,
                behavior: HitTestBehavior.opaque,
                child: Text(
                  subtitle.isNotEmpty ? subtitle : areaLabel,
                  style: AppTheme.body(
                    size: 13,
                    color: onOpenMaps != null
                        ? AppColors.primaryPurple
                        : AppColors.textGray,
                  ).copyWith(
                    decoration: onOpenMaps != null
                        ? TextDecoration.underline
                        : TextDecoration.none,
                    decorationColor:
                        AppColors.primaryPurple.withValues(alpha: 0.4),
                  ),
                ),
              ),
              if (onOpenMaps != null && mapsLabel != null) ...[
                const SizedBox(height: 10),
                PremiumButton(
                  label: mapsLabel!,
                  size: PremiumButtonSize.compact,
                  expanded: true,
                  showArrow: true,
                  onPressed: onOpenMaps,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.label,
    required this.name,
    required this.phone,
  });

  final String label;
  final String name;
  final String phone;

  Future<void> _call(BuildContext context) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return;
    try {
      await launchUrl(Uri(scheme: 'tel', path: digits));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.couldNotOpenDialer),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTheme.body(size: 11, color: AppColors.textGray),
              ),
              const SizedBox(height: 2),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.textDark,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (phone.trim().isNotEmpty)
          TextButton.icon(
            onPressed: () => _call(context),
            icon: const Icon(Icons.call_outlined, size: 18),
            label: Text(s.tapToCall),
          )
        else
          Text(
            '—',
            style: AppTheme.body(size: 12, color: AppColors.textGray),
          ),
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.item});

  final DeliveryOrderItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.textDark,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Qty ${item.quantity}',
                style: AppTheme.body(size: 12, color: AppColors.textGray),
              ),
            ],
          ),
        ),
        Text(
          item.priceLabel,
          style: AppTheme.body(
            size: 14,
            color: AppColors.primaryPurple,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
