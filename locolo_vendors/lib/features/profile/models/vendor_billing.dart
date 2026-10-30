import '../../../core/l10n/app_strings.dart';

class VendorBillingState {
  const VendorBillingState({
    this.billingMode = 'free',
    this.subscriptionActive = false,
    this.subscriptionExpired = false,
    this.subscriptionExpiringSoon = false,
    this.subscriptionExpiringInDays,
    this.hasSubscriptionHistory = false,
    this.isFirstTimeSubscriber = false,
    this.subscriptionExpiresAt,
    this.completedOrdersCount = 0,
    this.unitsSold = 0,
    this.subscriptionUnlockThreshold = 10,
    this.subscriptionUnlocked = false,
    this.catalogCompliant = true,
    this.canReceiveNewOrders = true,
    this.ordersBlockedReason,
    this.isOnline = true,
    this.isCustomerVisible = true,
    this.offlineDueToCatalog = false,
    this.offlineDueToSubscription = false,
  });

  final String billingMode;
  final bool subscriptionActive;
  final bool subscriptionExpired;
  final bool subscriptionExpiringSoon;
  final int? subscriptionExpiringInDays;
  final bool hasSubscriptionHistory;
  final bool isFirstTimeSubscriber;
  final String? subscriptionExpiresAt;
  final int completedOrdersCount;
  final int unitsSold;
  final int subscriptionUnlockThreshold;
  final bool subscriptionUnlocked;
  final bool catalogCompliant;
  final bool canReceiveNewOrders;
  final String? ordersBlockedReason;
  final bool isOnline;
  final bool isCustomerVisible;
  final bool offlineDueToCatalog;
  final bool offlineDueToSubscription;

  bool get isFreeMode => billingMode == 'free';
  bool get showsSubscriptionUi => billingMode == 'subscription';
  bool get showsUnlockProgress => isFreeMode && !subscriptionUnlocked;
  int get unitsRemainingToUnlock =>
      (subscriptionUnlockThreshold - unitsSold).clamp(
        0,
        subscriptionUnlockThreshold,
      );
  bool get needsSubscribeToGoOnline =>
      billingMode == 'subscription' && !subscriptionActive;
  bool get accountActivityDisabled => needsSubscribeToGoOnline;
  bool get ordersBlocked => !canReceiveNewOrders;
  String ordersBlockedMessage(AppStrings s) =>
      ordersBlockedReason ?? s.newOrdersPausedUntilActive;
  bool get showSubscriptionRenewalUi =>
      hasSubscriptionHistory && !isFirstTimeSubscriber;
  bool get showsOfflineBanner => !isOnline;

  DateTime? get subscriptionExpiryDate {
    final raw = subscriptionExpiresAt;
    if (raw == null || raw.isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;
    // API sends UTC; show / compare using the device local calendar day.
    return parsed.toLocal();
  }

  bool get hasActiveSubscriptionWindow {
    if (!subscriptionActive || subscriptionExpired) return false;
    final expiry = subscriptionExpiryDate;
    if (expiry == null) return false;
    return expiry.isAfter(DateTime.now());
  }

  /// Matches backend: renew/switch allowed in last 3 days before expiry.
  bool get canRenewOrSwitchNow {
    if (!hasActiveSubscriptionWindow) return true;
    final days = subscriptionDaysUntilExpiry;
    return days != null && days <= 3;
  }

  int? get subscriptionDaysUntilExpiry {
    final expiry = subscriptionExpiryDate;
    if (expiry == null) return null;
    final diff = expiry.difference(DateTime.now());
    if (!diff.isNegative && diff.inHours == 0) return 1;
    if (diff.isNegative) return 0;
    return (diff.inHours / 24).ceil();
  }

  String formattedSubscriptionExpiryDate(AppStrings s) {
    final expiry = subscriptionExpiryDate;
    if (expiry == null) return '—';
    final months = s.monthAbbreviations;
    return '${expiry.day} ${months[expiry.month - 1]} ${expiry.year}';
  }

  String subscriptionRepurchaseWaitLabel(AppStrings s) {
    final days = subscriptionDaysUntilExpiry;
    if (days == null) return s.afterCurrentPlanExpires;
    if (days <= 0) return s.now;
    if (days == 1) return s.in1Day;
    return s.inNDays(days);
  }

  String offlineBannerSubtitle(AppStrings s) {
    if (offlineDueToCatalog || !catalogCompliant) {
      return s.reduceCatalogToGoOnline;
    }
    if (subscriptionExpired) {
      return s.renewToGetOnline;
    }
    return s.subscribeNoNewOrders;
  }

  String offlineBannerSubtitleWithPending(
    AppStrings s, {
    bool paymentUnderReview = false,
  }) {
    if (paymentUnderReview) return s.paymentSubmittedWaitingAdmin;
    return offlineBannerSubtitle(s);
  }

  factory VendorBillingState.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const VendorBillingState();
    return VendorBillingState(
      billingMode: json['billingMode']?.toString() ?? 'free',
      subscriptionActive: json['subscriptionActive'] == true,
      subscriptionExpired: json['subscriptionExpired'] == true,
      subscriptionExpiringSoon: json['subscriptionExpiringSoon'] == true,
      subscriptionExpiringInDays:
          (json['subscriptionExpiringInDays'] as num?)?.toInt(),
      hasSubscriptionHistory: json['hasSubscriptionHistory'] == true,
      isFirstTimeSubscriber: json['isFirstTimeSubscriber'] == true,
      subscriptionExpiresAt: json['subscriptionExpiresAt']?.toString(),
      completedOrdersCount:
          (json['completedOrdersCount'] as num?)?.toInt() ?? 0,
      unitsSold: (json['unitsSold'] as num?)?.toInt() ?? 0,
      subscriptionUnlockThreshold:
          (json['subscriptionUnlockThreshold'] as num?)?.toInt() ?? 10,
      subscriptionUnlocked: json['subscriptionUnlocked'] == true,
      catalogCompliant: json['catalogCompliant'] != false,
      canReceiveNewOrders: json['canReceiveNewOrders'] != false,
      ordersBlockedReason: json['ordersBlockedReason']?.toString(),
      isOnline: json['isOnline'] != false,
      isCustomerVisible: json['isCustomerVisible'] != false,
      offlineDueToCatalog: json['offlineDueToCatalog'] == true,
      offlineDueToSubscription: json['offlineDueToSubscription'] == true,
    );
  }
}
