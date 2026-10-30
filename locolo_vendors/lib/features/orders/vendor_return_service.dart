import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';

class VendorReturnItem {
  const VendorReturnItem({
    required this.name,
    required this.quantity,
    required this.lineTotal,
    this.productId = '',
    this.shopName = '',
  });

  final String productId;
  final String name;
  final String shopName;
  final int quantity;
  final int lineTotal;

  factory VendorReturnItem.fromJson(Map<String, dynamic> json) {
    return VendorReturnItem(
      productId: json['productId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Item',
      shopName: json['shopName']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      lineTotal: (json['lineTotal'] as num?)?.toInt() ?? 0,
    );
  }
}

class VendorReturnPayment {
  const VendorReturnPayment({
    this.amountInr = 0,
    this.merchantVpa = '',
    this.payeeName = '',
    this.utr = '',
    this.utrSubmittedAt,
    this.failNote = '',
  });

  final int amountInr;
  final String merchantVpa;
  final String payeeName;
  final String utr;
  final DateTime? utrSubmittedAt;
  final String failNote;

  factory VendorReturnPayment.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const VendorReturnPayment();
    final submitted = json['utrSubmittedAt']?.toString();
    return VendorReturnPayment(
      amountInr: (json['amountInr'] as num?)?.toInt() ?? 0,
      merchantVpa: json['merchantVpa']?.toString() ?? '',
      payeeName: json['payeeName']?.toString() ?? '',
      utr: json['utr']?.toString() ?? '',
      utrSubmittedAt:
          submitted != null ? DateTime.tryParse(submitted) : null,
      failNote: json['failNote']?.toString() ?? '',
    );
  }
}

class VendorReturnRequest {
  const VendorReturnRequest({
    required this.id,
    required this.requestNumber,
    required this.orderNumber,
    required this.status,
    required this.type,
    required this.items,
    required this.refundAmountInr,
    required this.returnPayment,
    this.customerName = '',
    this.customerMobile = '',
    this.reasonNote = '',
    this.suggestedType = '',
    this.adminNote = '',
  });

  final String id;
  final String requestNumber;
  final String orderNumber;
  final String status;
  final String type;
  final String suggestedType;
  final String customerName;
  final String customerMobile;
  final String reasonNote;
  final String adminNote;
  final int refundAmountInr;
  final List<VendorReturnItem> items;
  final VendorReturnPayment returnPayment;

  bool get needsChoice => status == 'approved';
  bool get needsPay =>
      status == 'return_pay_pending' || status == 'return_pay_review';
  bool get canMarkReceived => status == 'exchange_awaiting_receive';
  bool get canMarkSent => status == 'exchange_received';
  bool get isClosed =>
      status == 'refunded' ||
      status == 'exchanged' ||
      status == 'rejected' ||
      status == 'cancelled';

  factory VendorReturnRequest.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => VendorReturnItem.fromJson(Map<String, dynamic>.from(row)))
        .toList();
    return VendorReturnRequest(
      id: json['id']?.toString() ?? '',
      requestNumber: json['requestNumber']?.toString() ?? '',
      orderNumber: json['orderNumber']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      type: json['type']?.toString() ?? 'pending',
      suggestedType: json['suggestedType']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? '',
      customerMobile: json['customerMobile']?.toString() ?? '',
      reasonNote: json['reasonNote']?.toString() ?? '',
      adminNote: json['adminNote']?.toString() ?? '',
      refundAmountInr: (json['refundAmountInr'] as num?)?.toInt() ?? 0,
      items: items,
      returnPayment: VendorReturnPayment.fromJson(
        json['returnPayment'] is Map
            ? Map<String, dynamic>.from(json['returnPayment'] as Map)
            : null,
      ),
    );
  }
}

class VendorReturnPaymentPreview {
  const VendorReturnPaymentPreview({
    required this.amountInr,
    required this.merchantVpa,
    required this.payeeName,
    required this.upiQrPayload,
    this.utr = '',
    this.status = '',
    this.failNote = '',
  });

  final int amountInr;
  final String merchantVpa;
  final String payeeName;
  final String upiQrPayload;
  final String utr;
  final String status;
  final String failNote;

  factory VendorReturnPaymentPreview.fromJson(Map<String, dynamic> json) {
    return VendorReturnPaymentPreview(
      amountInr: (json['amount'] as num?)?.toInt() ??
          (json['amountInr'] as num?)?.toInt() ??
          0,
      merchantVpa: json['upiId']?.toString() ??
          json['merchantVpa']?.toString() ??
          '',
      payeeName: json['payeeName']?.toString() ?? '',
      upiQrPayload: json['qrPayload']?.toString() ??
          json['upiQrPayload']?.toString() ??
          '',
      utr: json['existingUtr']?.toString() ?? json['utr']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      failNote: json['failNote']?.toString() ?? '',
    );
  }
}

class VendorReturnService {
  VendorReturnService({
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

  Future<List<VendorReturnRequest>> fetchReturns({String? status}) async {
    final token = await _token();
    final query =
        status != null && status.isNotEmpty ? '?status=$status' : '';
    final result = await _api.getJson('/api/vendors/returns$query', token: token);
    final rows = result['data']?['requests'] as List<dynamic>? ??
        result['data'] as List<dynamic>? ??
        [];
    return rows
        .whereType<Map>()
        .map((row) =>
            VendorReturnRequest.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<VendorReturnPaymentPreview> fetchPaymentPreview(String id) async {
    final token = await _token();
    final result = await _api.getJson(
      '/api/vendors/returns/$id/payment-preview',
      token: token,
    );
    final raw = result['data']?['preview'] ?? result['data'] ?? result;
    return VendorReturnPaymentPreview.fromJson(
      Map<String, dynamic>.from(raw as Map),
    );
  }

  Future<VendorReturnRequest> choosePath({
    required String id,
    required String choice,
  }) async {
    final token = await _token();
    final result = await _api.postJson(
      '/api/vendors/returns/$id/choose',
      token: token,
      body: {'choice': choice},
    );
    final request = result['data']?['request'] ?? result['data'] ?? result;
    return VendorReturnRequest.fromJson(Map<String, dynamic>.from(request as Map));
  }

  Future<VendorReturnRequest> submitUtr({
    required String id,
    required String utr,
  }) async {
    final token = await _token();
    final result = await _api.postJson(
      '/api/vendors/returns/$id/utr',
      token: token,
      body: {'utr': utr},
    );
    final request = result['data']?['request'] ?? result['data'] ?? result;
    return VendorReturnRequest.fromJson(Map<String, dynamic>.from(request as Map));
  }

  Future<VendorReturnRequest> markExchangeStep({
    required String id,
    required String step,
  }) async {
    final token = await _token();
    final result = await _api.postJson(
      '/api/vendors/returns/$id/exchange-step',
      token: token,
      body: {'step': step},
    );
    final request = result['data']?['request'] ?? result['data'] ?? result;
    return VendorReturnRequest.fromJson(Map<String, dynamic>.from(request as Map));
  }
}
