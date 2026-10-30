import '../../core/network/api_client.dart';
import '../../core/network/auth_storage.dart';
import 'models/order_models.dart';

class OrderStats {
  const OrderStats({
    required this.totalOrders,
    required this.todayEarnings,
    required this.monthlySales,
    required this.counts,
  });

  final int totalOrders;
  final int todayEarnings;
  final int monthlySales;
  final Map<String, int> counts;

  factory OrderStats.fromJson(Map<String, dynamic> json) {
    final countsRaw = json['counts'] as Map<String, dynamic>? ?? {};
    return OrderStats(
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      todayEarnings: (json['todayEarnings'] as num?)?.toInt() ?? 0,
      monthlySales: (json['monthlySales'] as num?)?.toInt() ?? 0,
      counts: countsRaw.map(
        (key, value) => MapEntry(key, (value as num?)?.toInt() ?? 0),
      ),
    );
  }
}

class OrdersPayload {
  const OrdersPayload({
    required this.orders,
    required this.stats,
  });

  final List<OrderData> orders;
  final OrderStats stats;
}

class OrderService {
  OrderService({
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

  Future<OrdersPayload> fetchOrders({String? status}) async {
    final query = status != null && status.isNotEmpty ? '?status=$status' : '';
    final token = await _token();

    final legacyFuture = _api.getJson(
      '/api/vendors/orders$query',
      token: token,
    );
    final cartFuture = _api.getJson(
      '/api/vendors/cart-orders$query',
      token: token,
    );

    Map<String, dynamic> legacyResult = {};
    Map<String, dynamic> cartResult = {};
    try {
      legacyResult = await legacyFuture;
    } catch (_) {
      legacyResult = {};
    }
    try {
      cartResult = await cartFuture;
    } catch (_) {
      cartResult = {};
    }

    final data = legacyResult['data'] as Map<String, dynamic>? ?? {};
    final ordersRaw = data['orders'] as List<dynamic>? ?? [];
    final statsRaw = data['stats'] as Map<String, dynamic>? ?? {};

    final legacyOrders = ordersRaw
        .whereType<Map>()
        .map((item) => OrderData.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    final cartRaw = cartResult['data']?['orders'] as List<dynamic>? ?? [];
    final cartOrders = cartRaw
        .whereType<Map>()
        .map(
          (item) =>
              OrderData.fromCustomerCartJson(Map<String, dynamic>.from(item)),
        )
        .toList();

    final merged = [...cartOrders, ...legacyOrders];
    merged.sort((a, b) {
      final aAt = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bAt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bAt.compareTo(aAt);
    });

    return OrdersPayload(
      orders: merged,
      stats: OrderStats.fromJson(statsRaw),
    );
  }

  Future<OrderData> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
    String? closureReason,
    bool isCustomerCart = false,
  }) async {
    if (isCustomerCart) {
      final result = await _api.patchJson(
        '/api/vendors/cart-orders/$orderId/status',
        token: await _token(),
        body: {'status': customerCartStatusToApi(status)},
      );
      final order = result['data']?['order'] as Map<String, dynamic>?;
      if (order == null) {
        throw ApiException('Invalid cart order response from server');
      }
      return OrderData.fromCustomerCartJson(order);
    }

    final body = <String, dynamic>{'status': orderStatusToApi(status)};
    if (closureReason != null && closureReason.trim().isNotEmpty) {
      body['closureReason'] = closureReason.trim();
    }

    final result = await _api.patchJson(
      '/api/vendors/orders/$orderId/status',
      token: await _token(),
      body: body,
    );

    final order = result['data']?['order'] as Map<String, dynamic>?;
    if (order == null) {
      throw ApiException('Invalid order response from server');
    }
    return OrderData.fromJson(order);
  }
}
