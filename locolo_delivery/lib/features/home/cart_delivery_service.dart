import '../../core/network/api_client.dart';
import '../../core/network/rider_auth_storage.dart';
import 'models/delivery_order.dart';

class DoorPaymentPreview {
  const DoorPaymentPreview({
    required this.orderId,
    required this.orderNumber,
    required this.amount,
    required this.amountLabel,
    required this.upiId,
    required this.payeeName,
    required this.qrPayload,
    required this.collected,
    this.method = '',
  });

  final String orderId;
  final String orderNumber;
  final double amount;
  final String amountLabel;
  final String upiId;
  final String payeeName;
  final String qrPayload;
  final bool collected;
  final String method;

  factory DoorPaymentPreview.fromJson(Map<String, dynamic> json) {
    return DoorPaymentPreview(
      orderId: json['orderId']?.toString() ?? '',
      orderNumber: json['orderNumber']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      amountLabel: json['amountLabel']?.toString() ?? '₹0',
      upiId: json['upiId']?.toString() ?? '',
      payeeName: json['payeeName']?.toString() ?? 'UZAIF Khan',
      qrPayload: json['qrPayload']?.toString() ?? '',
      collected: json['collected'] == true,
      method: json['method']?.toString() ?? '',
    );
  }
}

/// Cart orders available to online riders + accept / pick / deliver actions.
class CartDeliveryService {
  CartDeliveryService({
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

  Future<void> setOnlinePresence(bool isOnline) async {
    await _api.patchJson(
      '/api/riders/presence',
      token: await _token(),
      body: {'isOnline': isOnline},
    );
  }

  Future<List<DeliveryOrder>> fetchAvailableOffers() async {
    final result = await _api.getJson(
      '/api/riders/cart-orders?scope=available',
      token: await _token(),
    );
    return _mapList(result, asNew: true)
        .where((order) => order.status == DeliveryOrderStatus.newOrder)
        .toList();
  }

  Future<List<DeliveryOrder>> fetchMyActiveOrders() async {
    final result = await _api.getJson(
      '/api/riders/cart-orders?scope=mine',
      token: await _token(),
    );
    return _mapList(result, asNew: false);
  }

  Future<List<DeliveryOrder>> fetchDelivered({DateTime? since}) async {
    final dayStart = since ??
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final sinceIso = dayStart.toUtc().toIso8601String();
    final result = await _api.getJson(
      '/api/riders/cart-orders?status=delivered&since=$sinceIso&limit=100',
      token: await _token(),
    );
    return _mapList(result, asNew: false, delivered: true)
        .where((order) => !order.needsDoorPayment)
        .toList();
  }

  Future<List<DeliveryOrder>> fetchHistory({int months = 3}) async {
    final now = DateTime.now();
    final since = DateTime(now.year, now.month - (months - 1), 1);
    final sinceIso = since.toUtc().toIso8601String();
    final result = await _api.getJson(
      '/api/riders/cart-orders?scope=history&since=$sinceIso&limit=200',
      token: await _token(),
    );
    return _mapList(result, asNew: false, delivered: true);
  }

  Future<DeliveryOrder> acceptOrder(String orderId) async {
    final result = await _api.postJson(
      '/api/riders/cart-orders/$orderId/accept',
      token: await _token(),
      body: const {},
    );
    final order = result['data']?['order'] as Map<String, dynamic>?;
    if (order == null) throw ApiException('Invalid accept response');
    return _mapOrder(order, asNew: false);
  }

  Future<void> rejectOrder(String orderId) async {
    await _api.postJson(
      '/api/riders/cart-orders/$orderId/reject',
      token: await _token(),
      body: const {},
    );
  }

  Future<DeliveryOrder> markPicked(String orderId) async {
    final result = await _api.postJson(
      '/api/riders/cart-orders/$orderId/picked',
      token: await _token(),
      body: const {},
    );
    final order = result['data']?['order'] as Map<String, dynamic>?;
    if (order == null) throw ApiException('Invalid picked response');
    return _mapOrder(order, asNew: false);
  }

  Future<DeliveryOrder> reportUnableToDeliver({
    required String orderId,
    required String reason,
    String note = '',
  }) async {
    final result = await _api.postJson(
      '/api/riders/cart-orders/$orderId/unable-to-deliver',
      token: await _token(),
      body: {
        'reason': reason,
        if (note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
    final order = result['data']?['order'] as Map<String, dynamic>?;
    if (order == null) throw ApiException('Invalid unable-to-deliver response');
    // Treat as cancelled for this rider so Home removes it from Active.
    return _mapOrder(order, asNew: false).copyWith(
      status: DeliveryOrderStatus.cancelled,
      cancelReason: reason,
    );
  }

  Future<DeliveryOrder> markDeliveredWithProof({
    required String orderId,
    required String proofImagePath,
    required double latitude,
    required double longitude,
  }) async {
    final result = await _api.patchMultipart(
      '/api/riders/cart-orders/$orderId/delivered',
      token: await _token(),
      fileField: 'proof',
      filePath: proofImagePath,
      fields: {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
      },
    );
    final order = result['data']?['order'] as Map<String, dynamic>?;
    if (order == null) throw ApiException('Invalid deliver response');
    return _mapOrder(order, delivered: true);
  }

  Future<DoorPaymentPreview> fetchDoorPayment(String orderId) async {
    final result = await _api.getJson(
      '/api/riders/cart-orders/$orderId/door-payment',
      token: await _token(),
    );
    final data = result['data'];
    if (data is! Map) throw ApiException('Invalid door payment response');
    return DoorPaymentPreview.fromJson(Map<String, dynamic>.from(data));
  }

  Future<DeliveryOrder> confirmDoorPayment({
    required String orderId,
    required String method,
    String? paymentProofImagePath,
  }) async {
    final Map<String, dynamic> result;
    if (method == 'online') {
      final path = paymentProofImagePath?.trim() ?? '';
      if (path.isEmpty) {
        throw ApiException(
          'Upload a payment proof photo for online collection',
        );
      }
      result = await _api.postMultipart(
        '/api/riders/cart-orders/$orderId/door-payment',
        token: await _token(),
        fileField: 'paymentProof',
        filePath: path,
        fields: {'method': method},
      );
    } else {
      result = await _api.postJson(
        '/api/riders/cart-orders/$orderId/door-payment',
        token: await _token(),
        body: {'method': method},
      );
    }
    final order = result['data']?['order'] as Map<String, dynamic>?;
    if (order == null) throw ApiException('Invalid door payment response');
    return _mapOrder(order, delivered: true);
  }

  List<DeliveryOrder> _mapList(
    Map<String, dynamic> result, {
    required bool asNew,
    bool delivered = false,
  }) {
    final raw = result['data']?['orders'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map>()
        .map(
          (row) => _mapOrder(
            Map<String, dynamic>.from(row),
            asNew: asNew,
            delivered: delivered,
          ),
        )
        .toList();
  }

  DeliveryOrder _mapOrder(
    Map<String, dynamic> json, {
    bool asNew = false,
    bool delivered = false,
  }) {
    final items = (json['items'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) {
          final map = Map<String, dynamic>.from(row);
          final price = (map['price'] as num?)?.toInt() ?? 0;
          return DeliveryOrderItem(
            name: map['name']?.toString() ?? 'Item',
            quantity: (map['quantity'] as num?)?.toInt() ?? 1,
            priceLabel: '₹$price',
          );
        })
        .toList();

    String? shopName;
    if (json['items'] is List && (json['items'] as List).isNotEmpty) {
      final first = (json['items'] as List).first;
      if (first is Map) {
        shopName = first['shopName']?.toString();
      }
    }

    final total = (json['totalAmount'] as num?)?.toInt() ??
        (json['subtotal'] as num?)?.toInt() ??
        0;
    final statusRaw = json['status']?.toString() ?? '';
    final isCancelled = statusRaw == 'cancelled';
    final isDelivered = delivered || statusRaw == 'delivered';
    final assigned = json['assignedRiderId']?.toString().isNotEmpty == true;
    final pickedAt = DateTime.tryParse(json['riderPickedAt']?.toString() ?? '');
    final proofUrl = json['deliveryProof'] is Map
        ? (json['deliveryProof'] as Map)['imageUrl']?.toString() ?? ''
        : '';
    final door = json['doorPayment'] is Map
        ? Map<String, dynamic>.from(json['doorPayment'] as Map)
        : <String, dynamic>{};
    final paymentStatus = json['paymentStatus']?.toString() ?? '';
    final alreadyPaid = paymentStatus.toLowerCase() == 'paid';
    final needsDoor = !alreadyPaid &&
        (json['needsDoorPayment'] == true ||
            (isDelivered && door['collectedAt'] == null));

    DeliveryOrderStatus status;
    if (isCancelled) {
      status = DeliveryOrderStatus.cancelled;
    } else if (isDelivered) {
      status = DeliveryOrderStatus.completed;
    } else if (pickedAt != null) {
      status = DeliveryOrderStatus.picked;
    } else if (asNew && !assigned) {
      status = DeliveryOrderStatus.newOrder;
    } else {
      status = DeliveryOrderStatus.accepted;
    }

    final market = json['market']?.toString() ?? 'Aminabad';
    final drop = json['deliveryAddress']?.toString() ?? '';
    final vendorAddress = json['vendorAddress']?.toString().trim().isNotEmpty ==
            true
        ? json['vendorAddress'].toString()
        : market;
    final pickupArea =
        json['pickupArea']?.toString().trim().isNotEmpty == true
            ? json['pickupArea'].toString()
            : market;
    final dropArea = json['dropArea']?.toString().trim().isNotEmpty == true
        ? json['dropArea'].toString()
        : (drop.isNotEmpty ? drop : 'Customer drop');

    return DeliveryOrder(
      id: json['orderNumber']?.toString() ?? json['id']?.toString() ?? '',
      backendId: json['id']?.toString() ?? '',
      shopName: shopName?.isNotEmpty == true ? shopName! : 'Lane Cart shop',
      vendorAddress: vendorAddress,
      vendorPhone: json['vendorPhone']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerPhone: json['customerMobile']?.toString() ?? '',
      customerAddress: drop,
      products: items,
      amountLabel: '₹$total',
      amountInr: total,
      status: status,
      pickupArea: pickupArea,
      dropArea: dropArea,
      note: json['note']?.toString(),
      riderPickedAt: pickedAt,
      proofImageUrl: proofUrl,
      paymentMethod: json['paymentMethod']?.toString() ?? '',
      paymentStatus: paymentStatus,
      needsDoorPayment: needsDoor,
      doorPaymentMethod: door['method']?.toString() ?? '',
      cancelReason: json['cancelReason']?.toString() ?? '',
      completedAt: isDelivered
          ? DateTime.tryParse(
              (json['statusTimestamps'] is Map
                      ? (json['statusTimestamps'] as Map)['deliveredAt']
                      : null)
                  ?.toString() ??
                  '',
            )
          : null,
    );
  }
}
