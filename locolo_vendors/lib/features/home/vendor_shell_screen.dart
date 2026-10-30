import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../inventory/add_product_screen.dart';
import '../inventory/inventory_screen.dart';
import '../inventory/models/inventory_product.dart';
import '../orders/orders_screen.dart';
import '../profile/models/vendor_billing.dart';
import '../profile/profile_screen.dart';
import '../profile/widgets/subscription_active_plan_dialog.dart';
import '../orders/widgets/orders_blocked_banner.dart';
import 'home_service.dart';
import 'models/catalog_compliance.dart';
import 'widgets/catalog_limit_exceeded_dialog.dart';
import 'widgets/home_dashboard.dart';
import 'widgets/subscription_expired_dialog.dart';
import 'widgets/subscription_expiring_banner.dart';
import 'widgets/subscription_unlock_banner.dart';
import 'widgets/vendor_bottom_nav.dart';
import 'widgets/vendor_offline_banner.dart';

class VendorShellScreen extends StatefulWidget {
  const VendorShellScreen({super.key});

  @override
  State<VendorShellScreen> createState() => _VendorShellScreenState();
}

class _VendorShellScreenState extends State<VendorShellScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final _homeKey = GlobalKey<HomeDashboardState>();
  final _inventoryKey = GlobalKey<InventoryScreenState>();
  final _ordersKey = GlobalKey<OrdersScreenState>();
  final _profileKey = GlobalKey<ProfileScreenState>();
  final _homeService = HomeService();
  VendorBillingState _billing = const VendorBillingState();
  CatalogCompliance _catalogCompliance = const CatalogCompliance();
  Timer? _billingPollTimer;
  bool _loadingBilling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshBillingAndMaybeWarn();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _billingPollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_loadBilling());
    }
  }

  void _syncBillingPoll() {
    final shouldPoll = !_billing.isOnline;
    if (shouldPoll) {
      _billingPollTimer ??= Timer.periodic(
        const Duration(seconds: 15),
        (_) => unawaited(_loadBilling()),
      );
    } else {
      _billingPollTimer?.cancel();
      _billingPollTimer = null;
    }
  }

  Future<void> _loadBilling() async {
    if (_loadingBilling) return;
    _loadingBilling = true;
    try {
      final data = await _homeService.fetchHome();
      if (!mounted) return;
      final billingRaw = data['billing'] as Map<String, dynamic>?;
      final complianceRaw = data['catalogCompliance'] as Map<String, dynamic>?;
      setState(() {
        _billing = VendorBillingState.fromJson(billingRaw);
        _catalogCompliance = CatalogCompliance.fromJson(complianceRaw);
      });
      _inventoryKey.currentState?.setAccountActivityDisabled(
        _billing.accountActivityDisabled,
      );
      _inventoryKey.currentState?.setCatalogCompliance(_catalogCompliance);
      _syncBillingPoll();
    } catch (_) {
      // Keep last known billing; never assume "online" on failure.
      if (!mounted) return;
      _syncBillingPoll();
    } finally {
      _loadingBilling = false;
    }
  }

  Future<void> _onExpiringBannerTap() async {
    if (_billing.hasActiveSubscriptionWindow) {
      await showSubscriptionActivePlanDialog(context, billing: _billing);
      return;
    }
    await _openSubscribeFlow();
  }

  Future<void> _refreshBillingAndMaybeWarn() async {
    await _loadBilling();
    if (!mounted) return;
    if (_billing.accountActivityDisabled) {
      await showSubscriptionRequiredDialog(context, billing: _billing);
      return;
    }
    if (!_catalogCompliance.isCompliant) {
      await showCatalogLimitExceededDialog(
        context,
        compliance: _catalogCompliance,
        onGoToInventory: () => setState(() => _currentIndex = 1),
      );
    }
  }

  void _goToInventoryTab() {
    setState(() => _currentIndex = 1);
    _inventoryKey.currentState?.reload();
  }

  Future<void> _openSubscribeFlow() async {
    setState(() => _currentIndex = 3);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await _profileKey.currentState?.openSubscriptionSettings();
    if (!mounted) return;
    await _loadBilling();
  }

  Future<void> _openAddProduct() async {
    if (_billing.accountActivityDisabled) {
      if (mounted) {
        await showSubscriptionRequiredDialog(context, billing: _billing);
      }
      return;
    }

    if (!_catalogCompliance.isCompliant) {
      if (mounted) {
        await showCatalogLimitExceededDialog(
          context,
          compliance: _catalogCompliance,
          onGoToInventory: _goToInventoryTab,
        );
      }
      return;
    }

    final blockedReason = _inventoryKey.currentState?.addProductBlockedReason;
    if (blockedReason != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            blockedReason,
            style: const TextStyle(fontSize: 13),
          ),
          backgroundColor: AppColors.primaryPurple,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final product = await Navigator.of(context).push<InventoryProduct>(
      SmoothPageRoute(page: const AddProductScreen()),
    );

    if (product == null || !mounted) return;
    _inventoryKey.currentState?.addProduct(product);
    _homeKey.currentState?.reload();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.s.productAddedToInventory(product.name),
          style: const TextStyle(fontSize: 13),
        ),
        backgroundColor: AppColors.primaryPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _onTabTap(int index) async {
    setState(() => _currentIndex = index);

    if (index == 0) {
      _homeKey.currentState?.reload();
    } else if (index == 1) {
      _inventoryKey.currentState?.reload();
    } else if (index == 2) {
      _ordersKey.currentState?.reload();
    } else if (index == 3) {
      await _profileKey.currentState?.reload();
    }

    unawaited(_loadBilling());
  }

  @override
  Widget build(BuildContext context) {
    final showAddProductFab =
        _currentIndex == 1 &&
        !_billing.accountActivityDisabled &&
        _catalogCompliance.isCompliant;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (_billing.subscriptionExpiringSoon)
              SubscriptionExpiringBanner(
                billing: _billing,
                onTap: _onExpiringBannerTap,
              ),
            if (_billing.showsUnlockProgress)
              SubscriptionUnlockBanner(billing: _billing),
            if (_billing.ordersBlocked &&
                _billing.isOnline &&
                !_billing.needsSubscribeToGoOnline)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: OrdersBlockedBanner(billing: _billing),
              ),
            if (!_billing.isOnline)
              VendorOfflineBanner(
                billing: _billing,
                onSubscribeTap: _openSubscribeFlow,
                onCatalogTap: _goToInventoryTab,
              ),
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  HomeDashboard(key: _homeKey),
                  InventoryScreen(key: _inventoryKey),
                  OrdersScreen(key: _ordersKey),
                  ProfileScreen(
                    key: _profileKey,
                    onBillingMayHaveChanged: _loadBilling,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: showAddProductFab
          ? FloatingActionButton(
              onPressed: _openAddProduct,
              backgroundColor: AppColors.yellow,
              foregroundColor: AppColors.textDark,
              elevation: 4,
              child: const Icon(Icons.add_rounded, size: 28),
            )
          : null,
      bottomNavigationBar: VendorBottomNav(
        currentIndex: _currentIndex,
        onTap: _onTabTap,
      ),
    );
  }
}
