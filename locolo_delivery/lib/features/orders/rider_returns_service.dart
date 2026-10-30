import '../../core/network/api_client.dart';
import '../../core/network/rider_auth_storage.dart';

class RiderReturnAction {
  const RiderReturnAction({
    required this.key,
    required this.label,
    required this.hint,
  });

  final String key;
  final String label;
  final String hint;
}

class RiderReturnJob {
  const RiderReturnJob({
    required this.id,
    required this.requestNumber,
    required this.orderNumber,
    required this.type,
    required this.status,
    required this.statusLabel,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.vendorAddress,
    required this.vendorPhone,
    required this.itemsLabel,
    required this.isRiderActionable,
    this.riderAction,
  });

  final String id;
  final String requestNumber;
  final String orderNumber;
  final String type;
  final String status;
  final String statusLabel;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final String vendorAddress;
  final String vendorPhone;
  final String itemsLabel;
  final bool isRiderActionable;
  final RiderReturnAction? riderAction;
}

class RiderReturnsService {
  RiderReturnsService({
    ApiClient? apiClient,
    RiderAuthStorage? authStorage,
  })  : _api = apiClient ?? ApiClient(),
        _storage = authStorage ?? RiderAuthStorage();

  final ApiClient _api;
  final RiderAuthStorage _storage;

  Future<String> _token() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Please login again', statusCode: 401);
    }
    return token;
  }

  Future<List<RiderReturnJob>> fetchJobs() async {
    final result = await _api.getJson(
      '/api/riders/returns',
      token: await _token(),
    );
    final raw = result['data']?['returns'] as List<dynamic>? ?? [];
    return raw.whereType<Map>().map((row) {
      final map = Map<String, dynamic>.from(row);
      final items = map['items'] as List<dynamic>? ?? [];
      final names = items
          .whereType<Map>()
          .map((item) => item['name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .take(3)
          .join(', ');
      RiderReturnAction? action;
      if (map['riderAction'] is Map) {
        final a = Map<String, dynamic>.from(map['riderAction'] as Map);
        action = RiderReturnAction(
          key: a['key']?.toString() ?? '',
          label: a['label']?.toString() ?? '',
          hint: a['hint']?.toString() ?? '',
        );
      }
      return RiderReturnJob(
        id: map['id']?.toString() ?? '',
        requestNumber: map['requestNumber']?.toString() ?? '',
        orderNumber: map['orderNumber']?.toString() ?? '',
        type: map['type']?.toString() ?? '',
        status: map['status']?.toString() ?? '',
        statusLabel: map['statusLabel']?.toString() ?? '',
        customerName: map['customerName']?.toString() ?? 'Customer',
        customerPhone: map['customerMobile']?.toString() ?? '',
        customerAddress: map['customerAddress']?.toString() ?? '',
        vendorAddress: map['vendorAddress']?.toString() ?? '',
        vendorPhone: map['vendorPhone']?.toString() ?? '',
        itemsLabel: names.isNotEmpty ? names : 'Items',
        isRiderActionable: map['isRiderActionable'] == true,
        riderAction: action,
      );
    }).toList();
  }

  Future<RiderReturnJob> advance({
    required String requestId,
    required String action,
  }) async {
    final result = await _api.postJson(
      '/api/riders/returns/$requestId/action',
      token: await _token(),
      body: {'action': action},
    );
    final row = result['data']?['returnRequest'];
    if (row is! Map) throw ApiException('Invalid return response');
    final list = await fetchJobs();
    final match = list.where((job) => job.id == requestId).toList();
    if (match.isNotEmpty) return match.first;

    final map = Map<String, dynamic>.from(row);
    return RiderReturnJob(
      id: map['id']?.toString() ?? requestId,
      requestNumber: map['requestNumber']?.toString() ?? '',
      orderNumber: map['orderNumber']?.toString() ?? '',
      type: map['type']?.toString() ?? '',
      status: map['status']?.toString() ?? '',
      statusLabel: map['statusLabel']?.toString() ?? '',
      customerName: map['customerName']?.toString() ?? 'Customer',
      customerPhone: map['customerMobile']?.toString() ?? '',
      customerAddress: map['customerAddress']?.toString() ?? '',
      vendorAddress: map['vendorAddress']?.toString() ?? '',
      vendorPhone: map['vendorPhone']?.toString() ?? '',
      itemsLabel: 'Items',
      isRiderActionable: map['isRiderActionable'] == true,
    );
  }
}
