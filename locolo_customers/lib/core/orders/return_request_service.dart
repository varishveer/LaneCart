import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/device_id_store.dart';

class ReturnExchangeCandidate {
  const ReturnExchangeCandidate({
    required this.productId,
    required this.name,
    required this.price,
    this.imageUrl = '',
    this.stockLeft,
  });

  final String productId;
  final String name;
  final int price;
  final String imageUrl;
  final int? stockLeft;

  factory ReturnExchangeCandidate.fromJson(Map<String, dynamic> json) {
    return ReturnExchangeCandidate(
      productId: json['productId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Product',
      price: (json['price'] as num?)?.toInt() ?? 0,
      imageUrl: ApiConfig.resolveMediaUrl(json['imageUrl']?.toString()) ??
          json['imageUrl']?.toString() ??
          '',
      stockLeft: (json['stockLeft'] as num?)?.toInt(),
    );
  }
}

class ReturnLineOption {
  const ReturnLineOption({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.exchangeAvailable,
    this.vendorId = '',
    this.shopName = '',
    this.category = '',
    this.imageUrl = '',
    this.exchangeCandidates = const [],
  });

  final String productId;
  final String vendorId;
  final String shopName;
  final String name;
  final String category;
  final int quantity;
  final int unitPrice;
  final int lineTotal;
  final String imageUrl;
  final bool exchangeAvailable;
  final List<ReturnExchangeCandidate> exchangeCandidates;

  factory ReturnLineOption.fromJson(Map<String, dynamic> json) {
    final candidates = (json['exchangeCandidates'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) =>
            ReturnExchangeCandidate.fromJson(Map<String, dynamic>.from(row)))
        .toList();
    return ReturnLineOption(
      productId: json['productId']?.toString() ?? '',
      vendorId: json['vendorId']?.toString() ?? '',
      shopName: json['shopName']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Product',
      category: json['category']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt().clamp(1, 99) ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toInt() ?? 0,
      lineTotal: (json['lineTotal'] as num?)?.toInt() ?? 0,
      imageUrl: ApiConfig.resolveMediaUrl(json['imageUrl']?.toString()) ??
          json['imageUrl']?.toString() ??
          '',
      exchangeAvailable: json['exchangeAvailable'] == true,
      exchangeCandidates: candidates,
    );
  }
}

class ReturnEligibility {
  const ReturnEligibility({
    required this.eligible,
    required this.policyNote,
    required this.returnWindowMinutes,
    required this.suggestedType,
    required this.lineOptions,
    this.reason = '',
    this.windowExpiresAt,
    this.openRequest,
  });

  final bool eligible;
  final String reason;
  final String policyNote;
  final int returnWindowMinutes;
  final String suggestedType;
  final DateTime? windowExpiresAt;
  final List<ReturnLineOption> lineOptions;
  final Map<String, dynamic>? openRequest;

  factory ReturnEligibility.fromJson(Map<String, dynamic> json) {
    final lines = (json['lineOptions'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => ReturnLineOption.fromJson(Map<String, dynamic>.from(row)))
        .toList();
    final open = json['openRequest'];
    final windowMinutes = (json['returnWindowMinutes'] as num?)?.toInt();
    final legacyDays = (json['returnWindowDays'] as num?)?.toInt();
    return ReturnEligibility(
      eligible: json['eligible'] == true,
      reason: json['reason']?.toString() ?? '',
      policyNote: json['policyNote']?.toString() ?? '',
      returnWindowMinutes: windowMinutes ??
          (legacyDays != null ? legacyDays * 24 * 60 : 30),
      suggestedType: json['suggestedType']?.toString() ?? 'refund',
      windowExpiresAt: DateTime.tryParse(json['windowExpiresAt']?.toString() ?? ''),
      lineOptions: lines,
      openRequest: open is Map ? Map<String, dynamic>.from(open) : null,
    );
  }
}

class ReturnRequestSummary {
  const ReturnRequestSummary({
    required this.id,
    required this.requestNumber,
    required this.type,
    required this.status,
    required this.orderNumber,
    this.refundAmountInr = 0,
    this.adminNote = '',
    this.policyNote = '',
  });

  final String id;
  final String requestNumber;
  final String type;
  final String status;
  final String orderNumber;
  final int refundAmountInr;
  final String adminNote;
  final String policyNote;

  factory ReturnRequestSummary.fromJson(Map<String, dynamic> json) {
    return ReturnRequestSummary(
      id: json['id']?.toString() ?? '',
      requestNumber: json['requestNumber']?.toString() ?? '',
      type: json['type']?.toString() ?? 'refund',
      status: json['status']?.toString() ?? 'requested',
      orderNumber: json['orderNumber']?.toString() ?? '',
      refundAmountInr: (json['refundAmountInr'] as num?)?.toInt() ?? 0,
      adminNote: json['adminNote']?.toString() ?? '',
      policyNote: json['policyNote']?.toString() ?? '',
    );
  }
}

class ReturnRequestService {
  ReturnRequestService();

  Future<Map<String, String>> _headers() async {
    final deviceId = await DeviceIdStore.get();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  Future<ReturnEligibility> getEligibility(String orderId) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/customers/cart-orders/$orderId/return-eligibility',
    ).replace(queryParameters: {'deviceId': deviceId});
    final response = await http
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 12));
    final body = jsonDecode(response.body);
    if (response.statusCode >= 400 || body is! Map || body['success'] != true) {
      final message = body is Map
          ? (body['message']?.toString() ?? 'Could not check return eligibility')
          : 'Could not check return eligibility';
      throw Exception(message);
    }
    final data = (body['data'] as Map?)?.cast<String, dynamic>() ?? {};
    return ReturnEligibility.fromJson(data);
  }

  Future<ReturnRequestSummary> submit({
    required String orderId,
    required List<String> productIds,
    String reasonNote = '',
    String? selectedExchangeProductId,
  }) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final response = await http
        .post(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/customers/cart-orders/$orderId/returns',
          ),
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'productIds': productIds,
            'reasonNote': reasonNote,
            if (selectedExchangeProductId != null &&
                selectedExchangeProductId.isNotEmpty)
              'selectedExchangeProductId': selectedExchangeProductId,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final body = jsonDecode(response.body);
    if (response.statusCode >= 400 || body is! Map || body['success'] != true) {
      final message = body is Map
          ? (body['message']?.toString() ?? 'Could not submit return request')
          : 'Could not submit return request';
      throw Exception(message);
    }
    final request = (body['data']?['request'] as Map?)?.cast<String, dynamic>() ??
        {};
    return ReturnRequestSummary.fromJson(request);
  }

  Future<List<ReturnRequestSummary>> listMine() async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/returns')
        .replace(queryParameters: {'deviceId': deviceId});
    final response = await http
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 12));
    final body = jsonDecode(response.body);
    if (response.statusCode >= 400 || body is! Map || body['success'] != true) {
      return const [];
    }
    return (body['data']?['requests'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) =>
            ReturnRequestSummary.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }
}
