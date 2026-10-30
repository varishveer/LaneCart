import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/l10n/language_picker_dialog.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../auth/auth_service.dart';
import '../auth/login_screen.dart';
import '../landing/landing_screen.dart';
import 'change_password_screen.dart';
import 'edit_shop_details_screen.dart';
import 'help_support_screen.dart';
import 'models/shop_details.dart';
import 'models/vendor_billing.dart';
import 'profile_service.dart';
import 'subscription_settings_screen.dart';
import 'total_sales_screen.dart';
import 'widgets/profile_photo_sheet.dart';
import 'widgets/profile_shared_widgets.dart';
import 'widgets/subscription_unlock_card.dart';
import '../orders/price_requests_screen.dart';
import '../orders/vendor_returns_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.onBillingMayHaveChanged,
  });

  /// Called when subscription / billing-related screens close so the shell
  /// can refresh the offline banner without waiting for a tab switch.
  final Future<void> Function()? onBillingMayHaveChanged;

  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _profileService = ProfileService();
  ShopDetails _shopDetails = const ShopDetails(
    shopName: 'Your Shop',
    category: '',
    market: '',
    location: '',
    ownerName: '',
    mobile: '',
    subscriptionPlan: 'basic',
  );
  VendorBillingState _billing = const VendorBillingState();
  SubscriptionPlanId _activePlanId = SubscriptionPlanId.basic;
  int _totalOrders = 0;
  num _monthlySales = 0;
  bool _loading = true;
  String? _error;

  String get _monthlySalesLabel {
    final value = _monthlySales.round();
    if (value >= 100000) {
      return '₹${(value / 100000).toStringAsFixed(1)}L';
    }
    if (value >= 1000) {
      return '₹${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}k';
    }
    return '₹$value';
  }

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _loadProfile();
  }

  Future<void> reload() => _loadProfile();

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final payload = await _profileService.fetchProfile();
      if (!mounted) return;
      setState(() {
        _totalOrders = payload.stats.totalOrders;
        _monthlySales = payload.stats.monthlySales;
        _shopDetails = payload.profile.shopName.isEmpty
            ? payload.profile.copyWith(shopName: context.s.yourShop)
            : payload.profile;
        _billing = payload.billing;
        _activePlanId = _parsePlanId(_shopDetails);
        _loading = false;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401) {
        await _forceLogout();
        return;
      }
      setState(() {
        _loading = false;
        _error = error.message.isNotEmpty
            ? error.message
            : context.s.failedLoadProfile;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.s.failedLoadProfile;
      });
    }
  }

  Future<void> _forceLogout() async {
    final navigator = Navigator.of(context);
    await AuthService().logout();
    if (!mounted) return;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LandingScreen()),
      (route) => false,
    );
    navigator.push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  SubscriptionPlanId _parsePlanId(ShopDetails details) {
    return switch (details.subscriptionPlan) {
      'standard' => SubscriptionPlanId.standard,
      'gold' => SubscriptionPlanId.gold,
      _ => SubscriptionPlanId.basic,
    };
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _openTotalSales() {
    Navigator.of(context).push<void>(
      SmoothPageRoute(page: const TotalSalesScreen()),
    );
  }

  Future<void> openSubscriptionSettings() => _openSubscriptionSettings();

  Future<void> _openSubscriptionSettings() async {
    final updatedPlan = await Navigator.of(context).push<SubscriptionPlanId>(
      SmoothPageRoute(
        page: SubscriptionSettingsScreen(
          initialPlanId: _activePlanId,
          billing: _billing,
        ),
      ),
    );
    if (!mounted) return;
    if (updatedPlan != null) {
      setState(() => _activePlanId = updatedPlan);
    }
    await _loadProfile();
    await widget.onBillingMayHaveChanged?.call();
  }

  Future<void> _openEditShopDetails() async {
    final updated = await Navigator.of(context).push<ShopDetails>(
      SmoothPageRoute(
        page: EditShopDetailsScreen(initialDetails: _shopDetails),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() => _shopDetails = updated);
    await _loadProfile();
  }

  Future<void> _openProfilePhotoSheet() async {
    final result = await showProfilePhotoSheet(
      context,
      currentPhotoPath: _shopDetails.shopPhotoUrl,
    );
    if (result == null || !mounted) return;

    try {
      if (result.isEmpty) {
        final payload = await _profileService.removeProfilePhoto();
        if (!mounted) return;
        setState(() => _shopDetails = payload.profile);
        _showSnack(context.s.profilePhotoRemoved);
      } else if (!result.startsWith('http')) {
        final payload = await _profileService.uploadProfilePhoto(result);
        if (!mounted) return;
        setState(() => _shopDetails = payload.profile);
        _showSnack(context.s.profilePhotoUpdated);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      _showSnack(error.message);
    } catch (_) {
      if (!mounted) return;
      _showSnack(context.s.unableUpdatePhoto);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 13)),
        backgroundColor: AppColors.primaryPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _openChangePassword() async {
    await Navigator.of(context).push<void>(
      SmoothPageRoute(page: const ChangePasswordScreen()),
    );
  }

  void _openHelpSupport() {
    Navigator.of(context).push<void>(
      SmoothPageRoute(page: const HelpSupportScreen()),
    );
  }

  void _openPriceRequests() {
    Navigator.of(context).push<void>(
      SmoothPageRoute(page: const PriceRequestsScreen()),
    );
  }

  void _openReturns() {
    Navigator.of(context).push<void>(
      SmoothPageRoute(page: const VendorReturnsScreen()),
    );
  }

  void _onLogout() {
    final s = context.s;
    showPremiumDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(s.logout, style: AppTheme.headingSerif(size: 20)),
        content: Text(
          s.logoutConfirm,
          style: AppTheme.body(size: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.cancel, style: AppTheme.body(size: 14)),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              final navigator = Navigator.of(context);
              await AuthService().logout();
              if (!mounted) return;
              navigator.pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LandingScreen()),
                (route) => false,
              );
              navigator.push(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Text(s.logout),
          ),
        ],
      ),
    );
  }

  Future<void> _openLanguagePicker() async {
    await showLanguagePreferenceDialog(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final languageLabel = context.appLanguage.nativeLabel;

    if (_loading) {
      return const SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primaryPurple),
        ),
      );
    }

    if (_error != null) {
      return SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _loadProfile,
                  child: Text(s.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primaryPurple,
        onRefresh: _loadProfile,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  children: [
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 0,
                      child: const ProfileScreenHeader(),
                    ),
                    const SizedBox(height: 14),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: _ProfileShopCard(
                        shopDetails: _shopDetails,
                        onChangePhotoTap: _openProfilePhotoSheet,
                      ),
                    ),
                    const SizedBox(height: 14),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 2,
                      child: Row(
                        children: [
                          Expanded(
                            child: ProfileStatCard(
                              icon: Icons.payments_rounded,
                              accent: AppColors.royalBlue,
                              softAccent: AppColors.lavender,
                              label: s.monthlySales,
                              value: _monthlySalesLabel,
                              caption: s.thisMonth,
                              onTap: _openTotalSales,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ProfileStatCard(
                              icon: Icons.receipt_long_rounded,
                              accent: AppColors.electricBlue,
                              softAccent: const Color(0xFFE3F7FF),
                              label: s.totalOrders,
                              value: '$_totalOrders',
                              caption: s.allTime,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_billing.showsUnlockProgress) ...[
                      const SizedBox(height: 16),
                      StaggeredEntrance(
                        controller: _entranceController,
                        index: 3,
                        child: SubscriptionUnlockCard(billing: _billing),
                      ),
                    ],
                    const SizedBox(height: 16),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: _billing.showsUnlockProgress ? 4 : 3,
                      child: ProfileMenuSection(
                        title: s.shopManagement,
                        items: [
                          ProfileMenuItemData(
                            icon: Icons.handshake_outlined,
                            accent: AppColors.royalBlue,
                            softAccent: AppColors.lavender,
                            title: s.priceRequests,
                            onTap: _openPriceRequests,
                          ),
                          ProfileMenuItemData(
                            icon: Icons.replay_circle_filled_outlined,
                            accent: AppColors.goldBrown,
                            softAccent: const Color(0xFFFFF3E0),
                            title: s.returnsAndExchanges,
                            onTap: _openReturns,
                          ),
                          ProfileMenuItemData(
                            icon: Icons.edit_outlined,
                            accent: AppColors.electricBlue,
                            softAccent: const Color(0xFFE3F7FF),
                            title: s.editShopDetails,
                            onTap: _openEditShopDetails,
                          ),
                          if (_billing.showsSubscriptionUi)
                            ProfileMenuItemData(
                              icon: Icons.account_balance_wallet_outlined,
                              accent: AppColors.goldBrown,
                              softAccent: const Color(0xFFFFF3E0),
                              title: s.subscriptionSettings,
                              onTap: _openSubscriptionSettings,
                            ),
                          ProfileMenuItemData(
                            icon: Icons.lock_outline_rounded,
                            accent: AppColors.neonPurple,
                            softAccent: const Color(0xFFE3F7FF),
                            title: s.changePassword,
                            onTap: _openChangePassword,
                          ),
                          ProfileMenuItemData(
                            icon: Icons.translate_rounded,
                            accent: AppColors.royalBlue,
                            softAccent: AppColors.lavender,
                            title: s.appLanguage,
                            subtitle: languageLabel,
                            onTap: _openLanguagePicker,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: _billing.showsUnlockProgress ? 5 : 4,
                      child: ProfileMenuSection(
                        title: s.support,
                        items: [
                          ProfileMenuItemData(
                            icon: Icons.help_outline_rounded,
                            accent: AppColors.electricBlue,
                            softAccent: const Color(0xFFE3F7FF),
                            title: s.helpSupport,
                            onTap: _openHelpSupport,
                          ),
                          ProfileMenuItemData(
                            icon: Icons.logout_rounded,
                            accent: const Color(0xFFE53935),
                            softAccent: const Color(0xFFFFEBEE),
                            title: s.logout,
                            titleColor: const Color(0xFFE53935),
                            showChevron: false,
                            onTap: _onLogout,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    StaggeredEntrance(
                      controller: _entranceController,
                      index: _billing.showsUnlockProgress ? 6 : 5,
                      child: Text(
                        s.appVersionLabel,
                        style: AppTheme.body(
                          size: 11,
                          color: AppColors.textGray.withValues(alpha: 0.6),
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
}

class _ProfileShopCard extends StatelessWidget {
  const _ProfileShopCard({
    required this.shopDetails,
    required this.onChangePhotoTap,
  });

  final ShopDetails shopDetails;
  final VoidCallback onChangePhotoTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.1),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: onChangePhotoTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 92,
                  height: 92,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryPurple, AppColors.neonPurple],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryPurple.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: buildProfilePhotoImage(
                      photoPath: shopDetails.shopPhotoUrl,
                      fit: shopDetails.shopPhotoUrl == null
                          ? BoxFit.contain
                          : BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.yellow,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.edit_rounded,
                      size: 13,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            shopDetails.shopName,
            style: AppTheme.headingSerif(
              size: 22,
              color: AppColors.primaryPurple,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 15,
                color: AppColors.textGray.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  shopDetails.location.isNotEmpty
                      ? shopDetails.location
                      : shopDetails.market,
                  textAlign: TextAlign.center,
                  style: AppTheme.body(size: 13, color: AppColors.textGray),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
