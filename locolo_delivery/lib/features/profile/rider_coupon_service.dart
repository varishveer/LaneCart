import '../../core/network/api_client.dart';
import '../../core/network/rider_auth_storage.dart';

class RiderCouponValidation {
  const RiderCouponValidation({
    required this.valid,
    required this.creditAmount,
    required this.message,
    this.code = '',
  });

  final bool valid;
  final int creditAmount;
  final String message;
  final String code;

  factory RiderCouponValidation.fromJson(Map<String, dynamic> json) {
    final coupon = json['coupon'] as Map<String, dynamic>? ?? {};
    return RiderCouponValidation(
      valid: json['valid'] == true,
      creditAmount: (json['creditAmount'] as num?)?.toInt() ?? 0,
      message: json['message']?.toString() ?? '',
      code: coupon['code']?.toString() ?? '',
    );
  }
}

class RiderCouponRedeemResult {
  const RiderCouponRedeemResult({
    required this.creditAmount,
    required this.promoCreditBalance,
    required this.message,
    this.code = '',
  });

  final int creditAmount;
  final int promoCreditBalance;
  final String message;
  final String code;

  factory RiderCouponRedeemResult.fromJson(Map<String, dynamic> json) {
    final coupon = json['coupon'] as Map<String, dynamic>? ?? {};
    return RiderCouponRedeemResult(
      creditAmount: (json['creditAmount'] as num?)?.toInt() ?? 0,
      promoCreditBalance: (json['promoCreditBalance'] as num?)?.toInt() ?? 0,
      message: json['message']?.toString() ?? '',
      code: coupon['code']?.toString() ?? '',
    );
  }
}

class RiderCouponService {
  RiderCouponService({
    ApiClient? apiClient,
    RiderAuthStorage? authStorage,
  })  : _api = apiClient ?? ApiClient(),
        _storage = authStorage ?? RiderAuthStorage();

  final ApiClient _api;
  final RiderAuthStorage _storage;

  Future<String?> _token() => _storage.getToken();

  Future<RiderCouponValidation> validate(String code) async {
    final result = await _api.postJson(
      '/api/riders/coupons/validate',
      token: await _token(),
      body: {'code': code.trim()},
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return RiderCouponValidation.fromJson(data);
  }

  Future<RiderCouponRedeemResult> redeem(String code) async {
    final result = await _api.postJson(
      '/api/riders/coupons/redeem',
      token: await _token(),
      body: {'code': code.trim()},
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    return RiderCouponRedeemResult.fromJson(data);
  }
}
