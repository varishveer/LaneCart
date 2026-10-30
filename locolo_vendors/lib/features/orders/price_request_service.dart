import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';

class PriceRequestItem {
  const PriceRequestItem({
    required this.id,
    required this.requestNumber,
    required this.productName,
    required this.listedPrice,
    required this.requestedPrice,
    required this.quantity,
    required this.customerName,
    required this.customerMobile,
    required this.market,
    required this.status,
    required this.vendorNote,
    this.imageUrl,
    this.createdAt,
  });

  final String id;
  final String requestNumber;
  final String productName;
  final int listedPrice;
  final int requestedPrice;
  final int quantity;
  final String customerName;
  final String customerMobile;
  final String market;
  final String status;
  final String vendorNote;
  final String? imageUrl;
  final DateTime? createdAt;

  bool get isPending => status == 'pending';

  factory PriceRequestItem.fromJson(Map<String, dynamic> json) {
    return PriceRequestItem(
      id: json['id']?.toString() ?? '',
      requestNumber: json['requestNumber']?.toString() ?? '',
      productName: json['productName']?.toString() ?? 'Product',
      listedPrice: (json['listedPrice'] as num?)?.toInt() ?? 0,
      requestedPrice: (json['requestedPrice'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerMobile: json['customerMobile']?.toString() ?? '',
      market: json['market']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      vendorNote: json['vendorNote']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class PriceRequestService {
  PriceRequestService({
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

  Future<List<PriceRequestItem>> fetchRequests({String? status}) async {
    final query =
        status != null && status.isNotEmpty ? '?status=$status' : '';
    final result = await _api.getJson(
      '/api/vendors/price-requests$query',
      token: await _token(),
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    final raw = data['requests'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map>()
        .map((item) => PriceRequestItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<PriceRequestItem> updateStatus({
    required String requestId,
    required String status,
    String vendorNote = '',
  }) async {
    final result = await _api.patchJson(
      '/api/vendors/price-requests/$requestId',
      token: await _token(),
      body: {
        'status': status,
        'vendorNote': vendorNote,
      },
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};
    final row = Map<String, dynamic>.from(data['request'] as Map? ?? {});
    return PriceRequestItem.fromJson(row);
  }
}
