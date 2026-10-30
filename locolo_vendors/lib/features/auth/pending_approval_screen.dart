import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/l10n/l10n_scope.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../landing/landing_screen.dart';
import '../profile/help_support_screen.dart';
import '../profile/models/help_support_content.dart';
import 'auth_service.dart';
import 'login_screen.dart';
import 'vendor_auth_router.dart';

class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  final _authService = AuthService();
  Timer? _pollTimer;
  String? _shopName;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    unawaited(_loadCachedShopName());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _checkApproval(silent: true),
    );
  }

  Future<void> _loadCachedShopName() async {
    final vendor = await _authService.getStoredVendor();
    if (!mounted || vendor == null) return;
    final name = vendor['shopName']?.toString();
    if (name != null && name.isNotEmpty) {
      setState(() => _shopName = name);
    }
  }

  Future<void> _checkApproval({bool silent = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final vendor = await _authService.fetchMe();
      if (!mounted) return;
      if (vendor != null && isVendorActive(vendor)) {
        _pollTimer?.cancel();
        await VendorAuthRouter.openHomeForVendor(context, vendor);
        return;
      }
      if (vendor != null) {
        final name = vendor['shopName']?.toString();
        if (name != null && name.isNotEmpty) {
          setState(() => _shopName = name);
        }
      }
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              context.s.stillWaitingApproval,
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      }
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        _pollTimer?.cancel();
        await _authService.logout();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LandingScreen()),
          (route) => false,
        );
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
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
        return;
      }
      if (!silent && mounted) {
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
    } catch (_) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primaryPurple,
            content: Text(
              context.s.unableCheckApproval,
              style: AppTheme.body(size: 13, color: AppColors.white),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _logout() async {
    await _authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LandingScreen()),
      (route) => false,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final displayShopName = _shopName?.isNotEmpty == true
        ? _shopName!
        : s.yourShop;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryPurple,
                onRefresh: () => _checkApproval(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  children: [
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 0,
                      child: Column(
                        children: [
                          Image.asset(
                            'assets/images/lane_cart_logo.png',
                            width: 80,
                            height: 80,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            displayShopName,
                            textAlign: TextAlign.center,
                            style: AppTheme.headingSerif(
                              size: 24,
                              color: AppColors.primaryPurple,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.white, AppColors.lavender],
                          ),
                          borderRadius: BorderRadius.circular(22),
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
                            Icon(
                              Icons.hourglass_top_rounded,
                              size: 42,
                              color: AppColors.primaryPurple.withValues(alpha: 0.85),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              s.applicationUnderReview,
                              textAlign: TextAlign.center,
                              style: AppTheme.headingSerif(
                                size: 20,
                                color: AppColors.primaryPurple,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s.accessSoonBody,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(size: 14, height: 1.5),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.reviewWithin48Hours,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                size: 12,
                                color: AppColors.textGray,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 2,
                      child: PremiumButton(
                        label: _checking ? s.checking : s.checkApprovalStatus,
                        expanded: true,
                        isLoading: _checking,
                        onPressed: _checking ? null : () => _checkApproval(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 3,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            SmoothPageRoute(
                              page: const HelpSupportScreen(
                                scope: HelpSupportScope.support,
                              ),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          side: BorderSide(
                            color: AppColors.primaryPurple.withValues(alpha: 0.2),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          s.contactSupport,
                          style: AppTheme.body(
                            size: 14,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: TextButton(
                onPressed: _logout,
                child: Text(
                  s.logout,
                  style: AppTheme.body(
                    size: 14,
                    color: const Color(0xFFE53935),
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
