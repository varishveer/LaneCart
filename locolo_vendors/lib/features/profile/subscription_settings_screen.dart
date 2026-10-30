import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';
import 'models/vendor_billing.dart';
import 'profile_service.dart';
import 'subscription_payment_screen.dart';
import 'widgets/profile_shared_widgets.dart';
import 'widgets/subscription_active_plan_dialog.dart';

enum SubscriptionPlanId { basic, standard, gold }

class SubscriptionPlan {
  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.price,
    this.isBest = false,
    this.isPremium = false,
  });

  final SubscriptionPlanId id;
  final String name;
  final int price;
  final bool isBest;
  final bool isPremium;

  static const basic = SubscriptionPlan(
    id: SubscriptionPlanId.basic,
    name: 'Basic',
    price: 149,
  );

  static const standard = SubscriptionPlan(
    id: SubscriptionPlanId.standard,
    name: 'Standard',
    price: 249,
    isBest: true,
  );

  static const gold = SubscriptionPlan(
    id: SubscriptionPlanId.gold,
    name: 'Gold',
    price: 349,
    isPremium: true,
  );

  static const all = [basic, standard, gold];

  static SubscriptionPlan fromId(SubscriptionPlanId id) {
    return switch (id) {
      SubscriptionPlanId.basic => basic,
      SubscriptionPlanId.standard => standard,
      SubscriptionPlanId.gold => gold,
    };
  }

  String localizedName(AppStrings s) => switch (id) {
        SubscriptionPlanId.basic => s.basicPlan,
        SubscriptionPlanId.standard => s.standardPlan,
        SubscriptionPlanId.gold => s.goldPlan,
      };

  List<String> localizedFeatures(AppStrings s) => switch (id) {
        SubscriptionPlanId.basic => s.basicPlanFeatures,
        SubscriptionPlanId.standard => s.standardPlanFeatures,
        SubscriptionPlanId.gold => s.goldPlanFeatures,
      };
}

class SubscriptionSettingsScreen extends StatefulWidget {
  const SubscriptionSettingsScreen({
    super.key,
    this.initialPlanId = SubscriptionPlanId.standard,
    this.billing,
  });

  final SubscriptionPlanId initialPlanId;
  final VendorBillingState? billing;

  @override
  State<SubscriptionSettingsScreen> createState() =>
      _SubscriptionSettingsScreenState();
}

class _SubscriptionSettingsScreenState extends State<SubscriptionSettingsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late SubscriptionPlanId _activePlanId;
  bool _loadingPending = true;
  SubscriptionChangeRequest? _pendingRequest;
  final _profileService = ProfileService();

  @override
  void initState() {
    super.initState();
    _activePlanId = widget.initialPlanId;
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    unawaited(_loadPendingRequest());
  }

  Future<void> _loadPendingRequest() async {
    try {
      final pending = await _profileService.fetchSubscriptionRequest();
      if (!mounted) return;
      setState(() {
        _pendingRequest = pending;
        _loadingPending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPending = false);
    }
  }

  Future<void> _openPaymentScreen({
    required SubscriptionPlanId plan,
    SubscriptionChangeRequest? existingRequest,
  }) async {
    final updatedPlan = await Navigator.of(context).push<SubscriptionPlanId>(
      MaterialPageRoute(
        builder: (_) => SubscriptionPaymentScreen(
          selectedPlan: plan,
          activePlanId: _activePlanId,
          existingRequest: existingRequest,
        ),
      ),
    );
    if (!mounted) return;
    await _loadPendingRequest();
    if (updatedPlan != null) {
      setState(() => _activePlanId = updatedPlan);
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  SubscriptionPlan get _activePlan => SubscriptionPlan.fromId(_activePlanId);

  VendorBillingState get _billing =>
      widget.billing ?? const VendorBillingState();

  bool get _isFirstTime => _billing.isFirstTimeSubscriber;

  bool get _showActivePlanCard =>
      !_isFirstTime && _billing.showSubscriptionRenewalUi;

  List<SubscriptionPlan> get _listedPlans =>
      _isFirstTime ? SubscriptionPlan.all : _otherPlans;

  String _formatExpiry(String? iso, AppStrings s) {
    if (iso == null || iso.isEmpty) return s.renewBeforePlanEnds;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return s.renewBeforePlanEnds;
    final local = parsed.toLocal();
    final months = s.monthAbbreviations;
    return s.validUntilDate(local.day, months[local.month - 1], local.year);
  }

  Future<bool> _ensureCanChangePlan() async {
    if (_billing.canRenewOrSwitchNow) return true;
    await showSubscriptionActivePlanDialog(context, billing: _billing);
    return false;
  }

  Future<void> _buyAgain() async {
    if (_loadingPending) return;
    if (!await _ensureCanChangePlan()) return;

    if (_pendingRequest != null) {
      if (_pendingRequest!.requestedPlanId == _activePlanId) {
        await _openPaymentScreen(
          plan: _activePlanId,
          existingRequest: _pendingRequest,
        );
      } else {
        _showPendingSwitchBlocked();
      }
      return;
    }

    await _openPaymentScreen(plan: _activePlanId);
  }

  List<SubscriptionPlan> get _otherPlans =>
      SubscriptionPlan.all.where((plan) => plan.id != _activePlanId).toList();

  void _showPendingSwitchBlocked() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryPurple,
        content: Text(
          context.s.cancelPendingToSwitchPlan,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  Future<void> _selectPlan(SubscriptionPlan plan) async {
    if (_loadingPending) return;
    if (!_isFirstTime && plan.id == _activePlanId) return;
    if (!await _ensureCanChangePlan()) return;

    if (_pendingRequest != null) {
      if (_pendingRequest!.requestedPlanId == plan.id) {
        await _openPaymentScreen(
          plan: plan.id,
          existingRequest: _pendingRequest,
        );
      } else {
        _showPendingSwitchBlocked();
      }
      return;
    }

    await _openPaymentScreen(plan: plan.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final activePlan = _activePlan;
    final listedPlans = _listedPlans;
    final billing = _billing;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: ProfileSubScreenHeader(
                title: s.subscriptionSettings,
                onBack: () => Navigator.of(context).pop(_activePlanId),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  if (_isFirstTime) ...[
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 1,
                      child: _FirstTimeIntroBanner(
                        text: s.firstTimeSubscriptionBannerFor(
                          billing.subscriptionUnlockThreshold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_showActivePlanCard) ...[
                    const SizedBox(height: 12),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: _isFirstTime ? 2 : 1,
                      child: _ActivePlanCard(
                        plan: activePlan,
                        planName: activePlan.localizedName(s),
                        isExpired: billing.subscriptionExpired,
                        isActive: billing.subscriptionActive,
                        subtitle: billing.subscriptionActive
                            ? _formatExpiry(billing.subscriptionExpiresAt, s)
                            : billing.subscriptionExpired
                                ? s.previousPlanExpired
                                : s.completePaymentToActivate,
                        isBuyingAgain: _loadingPending,
                        onBuyAgain: _buyAgain,
                        strings: s,
                      ),
                    ),
                  ],
                  if (_pendingRequest != null) ...[
                    const SizedBox(height: 14),
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: 3,
                      child: _PendingApprovalBanner(
                        request: _pendingRequest!,
                        strings: s,
                        onViewQr: () => _openPaymentScreen(
                          plan: _pendingRequest!.requestedPlanId,
                          existingRequest: _pendingRequest,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: _pendingRequest == null
                        ? (_isFirstTime ? 3 : 3)
                        : 4,
                    child: ProfileSectionTitle(
                      title: _isFirstTime ? s.chooseAPlan : s.otherPlans,
                      subtitle: s.choosePlanPaySubtitle,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...listedPlans.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: StaggeredEntrance(
                        controller: _entranceController,
                        index: 5 + entry.key,
                        child: _PlanOptionCard(
                          plan: entry.value,
                          planName: entry.value.localizedName(s),
                          activePlan: activePlan,
                          isFirstTime: _isFirstTime,
                          isSwitching: _loadingPending,
                          pendingForThisPlan: _pendingRequest != null &&
                              _pendingRequest!.requestedPlanId ==
                                  entry.value.id,
                          hasOtherPending: _pendingRequest != null &&
                              _pendingRequest!.requestedPlanId !=
                                  entry.value.id,
                          strings: s,
                          onSwitch: () => _selectPlan(entry.value),
                        ),
                      ),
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

class _FirstTimeIntroBanner extends StatelessWidget {
  const _FirstTimeIntroBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.celebration_outlined,
            color: AppColors.primaryPurple,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTheme.body(
                size: 13,
                color: AppColors.textDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingApprovalBanner extends StatelessWidget {
  const _PendingApprovalBanner({
    required this.request,
    required this.onViewQr,
    required this.strings,
  });

  final SubscriptionChangeRequest request;
  final VoidCallback onViewQr;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final planLabel =
        request.requestedPlanLabel ?? request.requestedPlan;
    final waitingAdmin = request.hasSubmittedUtr;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                waitingAdmin
                    ? Icons.hourglass_top_rounded
                    : Icons.qr_code_scanner_rounded,
                color: AppColors.primaryPurple,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.paymentPendingForPlan(planLabel),
                  style: AppTheme.body(
                    size: 13,
                    color: AppColors.textDark,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AppTheme.rich(
            waitingAdmin
                ? strings.waitingAdminVerification
                : strings.scanQrSubmitUtr,
            style: AppTheme.body(size: 12, color: AppColors.textGray, height: 1.35),
          ),
          const SizedBox(height: 10),
          PremiumButton(
            label: waitingAdmin
                ? strings.viewPendingPayment
                : strings.viewQrPay,
            expanded: true,
            size: PremiumButtonSize.compact,
            onPressed: onViewQr,
          ),
        ],
      ),
    );
  }
}

class _ActivePlanCard extends StatelessWidget {
  const _ActivePlanCard({
    required this.plan,
    required this.planName,
    required this.onBuyAgain,
    required this.isBuyingAgain,
    required this.isActive,
    required this.isExpired,
    required this.subtitle,
    required this.strings,
  });

  final SubscriptionPlan plan;
  final String planName;
  final VoidCallback onBuyAgain;
  final bool isBuyingAgain;
  final bool isActive;
  final bool isExpired;
  final String subtitle;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryPurple, AppColors.neonPurple],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.22),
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isExpired ? strings.expiredPlan : strings.activePlan,
                  style: AppTheme.body(
                    size: 9.5,
                    color: AppColors.textDark,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                isExpired ? Icons.error_outline_rounded : Icons.verified_rounded,
                size: 22,
                color: AppColors.yellow,
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppTheme.heading(
            planName,
            size: 28,
            color: AppColors.white,
            weight: FontWeight.w700,
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppTheme.numberText(
                '₹${plan.price}/-',
                size: 30,
                color: AppColors.white,
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  strings.perMonth,
                  style: AppTheme.body(
                    size: 12,
                    color: AppColors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            style: AppTheme.body(
              size: 11.5,
              color: AppColors.white.withValues(alpha: 0.88),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: _PlanActionButton(
              label: isExpired ? strings.renewPlan : strings.buyAgain,
              outlined: false,
              backgroundColor: AppColors.yellow,
              foregroundColor: AppColors.textDark,
              isLoading: isBuyingAgain,
              onPressed: isBuyingAgain ? null : onBuyAgain,
            ),
          ),
          const SizedBox(height: 14),
          ...plan.localizedFeatures(strings).map(
            (feature) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: AppColors.yellow,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feature,
                      style: AppTheme.body(
                        size: 12,
                        color: AppColors.white.withValues(alpha: 0.92),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanOptionCard extends StatelessWidget {
  const _PlanOptionCard({
    required this.plan,
    required this.planName,
    required this.activePlan,
    required this.isFirstTime,
    required this.isSwitching,
    required this.pendingForThisPlan,
    required this.hasOtherPending,
    required this.onSwitch,
    required this.strings,
  });

  final SubscriptionPlan plan;
  final String planName;
  final SubscriptionPlan activePlan;
  final bool isFirstTime;
  final bool isSwitching;
  final bool pendingForThisPlan;
  final bool hasOtherPending;
  final VoidCallback onSwitch;
  final AppStrings strings;

  bool get _isUpgrade => !isFirstTime && plan.price > activePlan.price;
  bool get _isDowngrade => !isFirstTime && plan.price < activePlan.price;

  @override
  Widget build(BuildContext context) {
    if (plan.isPremium) {
      return _buildGoldCard(context);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.white, AppColors.lavender],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: plan.isBest
                  ? AppColors.gold
                  : AppColors.primaryPurple.withValues(alpha: 0.1),
              width: plan.isBest ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: _buildContent(context, light: false),
        ),
        if (plan.isBest)
          Positioned(
            top: -9,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.gold,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  strings.bestBadge,
                  style: AppTheme.body(
                    size: 9,
                    color: AppColors.white,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGoldCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryPurple,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: _buildContent(context, light: true),
    );
  }

  Widget _buildContent(BuildContext context, {required bool light}) {
    final titleColor = light ? AppColors.white : AppColors.textDark;
    final subColor = light
        ? AppColors.white.withValues(alpha: 0.8)
        : AppColors.textGray;
    final featureColor = light ? AppColors.white : AppColors.textGray;
    final iconColor = light ? AppColors.yellow : AppColors.primaryPurple;
    final priceColor = light ? AppColors.white : AppColors.primaryPurple;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          planName,
          style: AppTheme.headingSerif(size: 20, color: titleColor),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AppTheme.numberText(
              '₹${plan.price}/-',
              size: 26,
              color: priceColor,
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                strings.perMonth,
                style: AppTheme.body(size: 11, color: subColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...plan.localizedFeatures(strings).map(
          (feature) => Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_circle_rounded, size: 15, color: iconColor),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    feature,
                    style: AppTheme.body(
                      size: 11.5,
                      color: featureColor,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _PlanActionButton(
          label: _actionLabel,
          outlined: !(plan.isPremium || plan.isBest),
          backgroundColor: plan.isPremium ? AppColors.yellow : null,
          foregroundColor:
              plan.isPremium ? AppColors.primaryPurpleDark : null,
          isLoading: isSwitching,
          onPressed: isSwitching ? null : onSwitch,
        ),
      ],
    );
  }

  String get _actionLabel {
    if (pendingForThisPlan) return strings.viewPendingPayment;
    if (hasOtherPending) return strings.cancelPendingToSwitchPlan;
    if (isFirstTime) return strings.subscribeToPlanName(planName);
    if (_isUpgrade) return strings.upgradeToPlanName(planName);
    if (_isDowngrade) return strings.switchToPlanName(planName);
    return strings.selectPlanName(planName);
  }
}

class _PlanActionButton extends StatelessWidget {
  const _PlanActionButton({
    required this.label,
    required this.onPressed,
    required this.isLoading,
    this.outlined = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool outlined;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    if (!outlined && backgroundColor == null && foregroundColor == null) {
      return PremiumButton(
        label: label,
        expanded: true,
        borderRadius: 24,
        isLoading: isLoading,
        onPressed: onPressed,
      );
    }

    final fillColor = outlined
        ? AppColors.white
        : (backgroundColor ?? AppColors.primaryPurple);
    final textColor = outlined
        ? AppColors.primaryPurple
        : (foregroundColor ?? AppColors.white);

    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(24),
          border: outlined
              ? Border.all(color: AppColors.primaryPurple, width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
              color: outlined
                  ? AppColors.primaryPurple.withValues(alpha: 0.14)
                  : fillColor.withValues(alpha: 0.26),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isLoading ? null : onPressed,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: isLoading
                  ? const SizedBox(
                      height: 22,
                      child: Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              size: 15,
                              color: textColor,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: textColor,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
