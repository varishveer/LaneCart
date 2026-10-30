import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';
import 'models/shop_details.dart';
import 'models/vendor_billing.dart';
import 'subscription_settings_screen.dart';

class ProfilePayload {
  const ProfilePayload({
    required this.profile,
    required this.stats,
    this.billing = const VendorBillingState(),
    this.subscriptionRequest,
  });

  final ShopDetails profile;
  final ProfileStats stats;
  final VendorBillingState billing;
  final SubscriptionChangeRequest? subscriptionRequest;

  factory ProfilePayload.fromJson(Map<String, dynamic> json) {
    final profileRaw = json['profile'] as Map<String, dynamic>? ?? {};
    final statsRaw = json['stats'] as Map<String, dynamic>? ?? {};
    final requestRaw = json['subscriptionRequest'] as Map<String, dynamic>?;
    final billingRaw = json['billing'] as Map<String, dynamic>? ??
        profileRaw['billing'] as Map<String, dynamic>?;
    return ProfilePayload(
      profile: ShopDetails.fromJson(profileRaw),
      stats: ProfileStats.fromJson(statsRaw),
      billing: VendorBillingState.fromJson(billingRaw),
      subscriptionRequest: requestRaw == null
          ? null
          : SubscriptionChangeRequest.fromJson(requestRaw),
    );
  }
}

class SubscriptionChangeRequest {
  const SubscriptionChangeRequest({
    required this.id,
    required this.currentPlan,
    required this.requestedPlan,
    required this.amount,
    required this.qrPayload,
    required this.upiId,
    required this.payeeName,
    this.payerUpiId,
    this.paymentUtr,
    this.utrSubmittedAt,
    required this.paymentNote,
    required this.status,
    this.currentPlanLabel,
    this.requestedPlanLabel,
    this.rejectionReason,
  });

  final String id;
  final String currentPlan;
  final String requestedPlan;
  final num amount;
  final String qrPayload;
  final String upiId;
  final String payeeName;
  final String? payerUpiId;
  final String? paymentUtr;
  final String? utrSubmittedAt;
  final String paymentNote;
  final String status;
  final String? currentPlanLabel;
  final String? requestedPlanLabel;
  final String? rejectionReason;

  SubscriptionPlanId get requestedPlanId => SubscriptionPlanId.values.firstWhere(
        (plan) => plan.name == requestedPlan,
        orElse: () => SubscriptionPlanId.standard,
      );

  bool get hasSubmittedUtr =>
      paymentUtr != null && paymentUtr!.trim().isNotEmpty;

  bool get isRejected => status == 'rejected';
  bool get isCancelled => status == 'cancelled';
  bool get isApproved => status == 'approved';

  factory SubscriptionChangeRequest.fromJson(Map<String, dynamic> json) {
    return SubscriptionChangeRequest(
      id: json['id']?.toString() ?? '',
      currentPlan: json['currentPlan']?.toString() ?? 'standard',
      requestedPlan: json['requestedPlan']?.toString() ?? 'standard',
      amount: json['amount'] as num? ?? 0,
      qrPayload: json['qrPayload']?.toString() ?? '',
      upiId: json['upiId']?.toString() ?? '',
      payeeName: json['payeeName']?.toString() ?? '',
      payerUpiId: json['payerUpiId']?.toString(),
      paymentUtr: json['paymentUtr']?.toString(),
      utrSubmittedAt: json['utrSubmittedAt']?.toString(),
      paymentNote: json['paymentNote']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      currentPlanLabel: json['currentPlanLabel']?.toString(),
      requestedPlanLabel: json['requestedPlanLabel']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
    );
  }
}

class SubscriptionRequestLookup {
  const SubscriptionRequestLookup({this.pending, this.latest});

  final SubscriptionChangeRequest? pending;
  final SubscriptionChangeRequest? latest;
}

class SubscriptionPaymentPreview {
  const SubscriptionPaymentPreview({
    required this.currentPlan,
    required this.requestedPlan,
    required this.amount,
    required this.qrPayload,
    required this.upiId,
    required this.payeeName,
    required this.paymentNote,
    this.currentPlanLabel,
    this.requestedPlanLabel,
    this.originalAmount,
    this.couponCode = '',
    this.couponDiscount = 0,
  });

  final String currentPlan;
  final String requestedPlan;
  final num amount;
  final String qrPayload;
  final String upiId;
  final String payeeName;
  final String paymentNote;
  final String? currentPlanLabel;
  final String? requestedPlanLabel;
  final num? originalAmount;
  final String couponCode;
  final num couponDiscount;

  SubscriptionPlanId get requestedPlanId => SubscriptionPlanId.values.firstWhere(
        (plan) => plan.name == requestedPlan,
        orElse: () => SubscriptionPlanId.standard,
      );

  factory SubscriptionPaymentPreview.fromJson(Map<String, dynamic> json) {
    return SubscriptionPaymentPreview(
      currentPlan: json['currentPlan']?.toString() ?? 'standard',
      requestedPlan: json['requestedPlan']?.toString() ?? 'standard',
      amount: json['amount'] as num? ?? 0,
      qrPayload: json['qrPayload']?.toString() ?? '',
      upiId: json['upiId']?.toString() ?? '',
      payeeName: json['payeeName']?.toString() ?? '',
      paymentNote: json['paymentNote']?.toString() ?? '',
      currentPlanLabel: json['currentPlanLabel']?.toString(),
      requestedPlanLabel: json['requestedPlanLabel']?.toString(),
      originalAmount: json['originalAmount'] as num?,
      couponCode: json['couponCode']?.toString() ?? '',
      couponDiscount: json['couponDiscount'] as num? ?? 0,
    );
  }
}

class ProfileStats {
  const ProfileStats({
    required this.totalOrders,
    required this.monthlySales,
  });

  final int totalOrders;
  final num monthlySales;

  factory ProfileStats.fromJson(Map<String, dynamic> json) {
    return ProfileStats(
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      monthlySales: json['monthlySales'] as num? ?? 0,
    );
  }
}

class ProfileService {
  ProfileService({
    ApiClient? apiClient,
    AuthStorage? authStorage,
  })  : _api = apiClient ?? ApiClient(),
        _storage = authStorage ?? AuthStorage();

  final ApiClient _api;
  final AuthStorage _storage;

  Future<String> _token() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Please login again', statusCode: 401);
    }
    return token;
  }

  Future<ProfilePayload> fetchProfile() async {
    final result = await _api.getJson(
      '/api/vendors/profile',
      token: await _token(),
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return ProfilePayload.fromJson(data);
  }

  Future<ProfilePayload> updateProfile({
    required String shopName,
    required String category,
    required String market,
    required String location,
    required String ownerName,
    required String mobile,
    String? description,
    String? paymentUtrId,
  }) async {
    final result = await _api.patchJson(
      '/api/vendors/profile',
      token: await _token(),
      body: {
        'shopName': shopName,
        'category': category,
        'market': market,
        'location': location,
        'ownerName': ownerName,
        'mobile': mobile,
        'description': description ?? '',
        if (paymentUtrId != null) 'paymentUtrId': paymentUtrId.trim(),
      },
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return ProfilePayload.fromJson(data);
  }

  Future<ProfilePayload> uploadPaymentQr(String filePath) async {
    final result = await _api.patchMultipart(
      '/api/vendors/profile/payment-qr',
      token: await _token(),
      fileField: 'paymentQr',
      filePath: filePath,
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return ProfilePayload.fromJson(data);
  }

  Future<ProfilePayload> removePaymentQr() async {
    final result = await _api.deleteJson(
      '/api/vendors/profile/payment-qr',
      token: await _token(),
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return ProfilePayload.fromJson(data);
  }

  Future<SubscriptionChangeRequest?> fetchSubscriptionRequest() async {
    final lookup = await fetchSubscriptionRequestLookup();
    return lookup.pending;
  }

  Future<SubscriptionRequestLookup> fetchSubscriptionRequestLookup() async {
    final result = await _api.getJson(
      '/api/vendors/profile/subscription/request',
      token: await _token(),
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    final requestRaw = data['request'] as Map<String, dynamic>?;
    final latestRaw = data['latest'] as Map<String, dynamic>?;
    return SubscriptionRequestLookup(
      pending: requestRaw == null
          ? null
          : SubscriptionChangeRequest.fromJson(requestRaw),
      latest: latestRaw == null
          ? null
          : SubscriptionChangeRequest.fromJson(latestRaw),
    );
  }

  Future<SubscriptionPaymentPreview> fetchSubscriptionPreview(
    SubscriptionPlanId planId, {
    String? couponCode,
  }) async {
    final params = <String, String>{
      'subscriptionPlan': planId.name,
    };
    final code = couponCode?.trim();
    if (code != null && code.isNotEmpty) {
      params['couponCode'] = code;
    }
    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    final result = await _api.getJson(
      '/api/vendors/profile/subscription/preview?$query',
      token: await _token(),
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    final previewRaw = data['preview'] as Map<String, dynamic>? ?? {};
    return SubscriptionPaymentPreview.fromJson(previewRaw);
  }

  Future<SubscriptionChangeRequest> submitSubscriptionRequest(
    SubscriptionPlanId planId,
    String paymentUtr, {
    String? couponCode,
  }) async {
    final body = <String, dynamic>{
      'subscriptionPlan': planId.name,
      'paymentUtr': paymentUtr.trim(),
    };
    final code = couponCode?.trim();
    if (code != null && code.isNotEmpty) {
      body['couponCode'] = code;
    }
    final result = await _api.postJson(
      '/api/vendors/profile/subscription/request',
      token: await _token(),
      body: body,
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    final requestRaw = data['request'] as Map<String, dynamic>? ?? {};
    return SubscriptionChangeRequest.fromJson(requestRaw);
  }

  Future<SubscriptionChangeRequest> submitSubscriptionPaymentUtr(
    String paymentUtr,
  ) async {
    final result = await _api.patchJson(
      '/api/vendors/profile/subscription/request/utr',
      token: await _token(),
      body: {
        'paymentUtr': paymentUtr.trim(),
      },
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    final requestRaw = data['request'] as Map<String, dynamic>? ?? {};
    return SubscriptionChangeRequest.fromJson(requestRaw);
  }

  Future<void> cancelSubscriptionRequest() async {
    await _api.deleteJson(
      '/api/vendors/profile/subscription/request',
      token: await _token(),
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.patchJson(
      '/api/vendors/profile/password',
      token: await _token(),
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  Future<ProfilePayload> uploadProfilePhoto(String filePath) async {
    final result = await _api.patchMultipart(
      '/api/vendors/profile/photo',
      token: await _token(),
      fileField: 'shopPhoto',
      filePath: filePath,
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return ProfilePayload.fromJson(data);
  }

  Future<ProfilePayload> removeProfilePhoto() async {
    final result = await _api.deleteJson(
      '/api/vendors/profile/photo',
      token: await _token(),
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return ProfilePayload.fromJson(data);
  }

  Future<ProfileSalesPayload> fetchSales() async {
    final result = await _api.getJson(
      '/api/vendors/profile/sales',
      token: await _token(),
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return ProfileSalesPayload.fromJson(data);
  }
}

class ProfileSalesPayload {
  const ProfileSalesPayload({
    required this.monthlySales,
    required this.stats,
  });

  final List<MonthlySaleRecord> monthlySales;
  final ProfileStats stats;

  factory ProfileSalesPayload.fromJson(Map<String, dynamic> json) {
    final rows = json['monthlySales'] as List<dynamic>? ?? [];
    return ProfileSalesPayload(
      monthlySales: rows
          .map((row) => MonthlySaleRecord.fromJson(row as Map<String, dynamic>))
          .toList(),
      stats: ProfileStats.fromJson(
        json['stats'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class MonthlySaleRecord {
  const MonthlySaleRecord({
    required this.monthLabel,
    required this.amount,
    required this.orderCount,
  });

  final String monthLabel;
  final int amount;
  final int orderCount;

  factory MonthlySaleRecord.fromJson(Map<String, dynamic> json) {
    return MonthlySaleRecord(
      monthLabel: json['monthLabel']?.toString() ?? '',
      amount: (json['amount'] as num?)?.round() ?? 0,
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
    );
  }
}
