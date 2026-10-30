import '../../core/network/api_client.dart';
import '../../core/network/rider_auth_storage.dart';

class RiderCollectionPeriod {
  const RiderCollectionPeriod({
    required this.ordersCount,
    required this.cashCollected,
    required this.upiCollected,
    required this.moneyCollected,
    required this.moneyRemitted,
    required this.moneyPaid,
    required this.pendingDue,
  });

  final int ordersCount;
  final int cashCollected;
  final int upiCollected;
  final int moneyCollected;
  final int moneyRemitted;
  final int moneyPaid;
  final int pendingDue;

  static const empty = RiderCollectionPeriod(
    ordersCount: 0,
    cashCollected: 0,
    upiCollected: 0,
    moneyCollected: 0,
    moneyRemitted: 0,
    moneyPaid: 0,
    pendingDue: 0,
  );

  factory RiderCollectionPeriod.fromJson(Map<String, dynamic>? map) {
    if (map == null) return empty;
    return RiderCollectionPeriod(
      ordersCount: (map['ordersCount'] as num?)?.toInt() ?? 0,
      cashCollected: (map['cashCollected'] as num?)?.toInt() ?? 0,
      upiCollected: (map['upiCollected'] as num?)?.toInt() ?? 0,
      moneyCollected: (map['moneyCollected'] as num?)?.toInt() ?? 0,
      moneyRemitted: (map['moneyRemitted'] as num?)?.toInt() ?? 0,
      moneyPaid: (map['moneyPaid'] as num?)?.toInt() ?? 0,
      pendingDue: (map['pendingDue'] as num?)?.toInt() ?? 0,
    );
  }
}

class RiderCollectedOrder {
  const RiderCollectedOrder({
    required this.orderId,
    required this.amount,
    required this.method,
    required this.deliveredAt,
    this.customerName = '',
  });

  final String orderId;
  final int amount;
  final String method;
  final DateTime? deliveredAt;
  final String customerName;
}

class RiderSettlementRow {
  const RiderSettlementRow({
    required this.id,
    required this.type,
    required this.amount,
    required this.note,
    required this.settledAt,
  });

  final String id;
  final String type;
  final int amount;
  final String note;
  final DateTime? settledAt;
}

class RiderEarningsSnapshot {
  const RiderEarningsSnapshot({
    required this.today,
    required this.week,
    required this.month,
    required this.lifetime,
    required this.todayOrders,
    required this.yesterdayOrders,
    required this.weekOrders,
    required this.monthOrders,
    required this.cashHeldOrders,
    required this.remittanceSettlements,
    required this.payoutSettlements,
    required this.recentSettlements,
  });

  final RiderCollectionPeriod today;
  final RiderCollectionPeriod week;
  final RiderCollectionPeriod month;
  final RiderCollectionPeriod lifetime;
  final List<RiderCollectedOrder> todayOrders;
  final List<RiderCollectedOrder> yesterdayOrders;
  final List<RiderCollectedOrder> weekOrders;
  final List<RiderCollectedOrder> monthOrders;
  final List<RiderCollectedOrder> cashHeldOrders;
  final List<RiderSettlementRow> remittanceSettlements;
  final List<RiderSettlementRow> payoutSettlements;
  final List<RiderSettlementRow> recentSettlements;

  static const empty = RiderEarningsSnapshot(
    today: RiderCollectionPeriod.empty,
    week: RiderCollectionPeriod.empty,
    month: RiderCollectionPeriod.empty,
    lifetime: RiderCollectionPeriod.empty,
    todayOrders: [],
    yesterdayOrders: [],
    weekOrders: [],
    monthOrders: [],
    cashHeldOrders: [],
    remittanceSettlements: [],
    payoutSettlements: [],
    recentSettlements: [],
  );
}

class RiderEarningsService {
  RiderEarningsService({
    ApiClient? apiClient,
    RiderAuthStorage? authStorage,
  })  : _api = apiClient ?? ApiClient(),
        _storage = authStorage ?? RiderAuthStorage();

  final ApiClient _api;
  final RiderAuthStorage _storage;

  Future<RiderEarningsSnapshot> fetchEarnings() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      throw ApiException('Please login again', statusCode: 401);
    }

    final result = await _api.getJson(
      '/api/riders/earnings',
      token: token,
    );
    final data = result['data'] as Map<String, dynamic>? ?? {};

    List<RiderCollectedOrder> mapOrders(dynamic raw) {
      final list = raw is List ? raw : const [];
      return list.whereType<Map>().map((row) {
        final map = Map<String, dynamic>.from(row);
        return RiderCollectedOrder(
          orderId: map['orderId']?.toString() ?? '',
          amount: (map['amount'] as num?)?.toInt() ?? 0,
          method: map['method']?.toString() ?? 'unknown',
          deliveredAt: DateTime.tryParse(map['deliveredAt']?.toString() ?? ''),
          customerName: map['customerName']?.toString() ?? '',
        );
      }).toList();
    }

    List<RiderSettlementRow> mapSettlements(dynamic raw) {
      final list = raw is List ? raw : const [];
      return list.whereType<Map>().map((row) {
        final map = Map<String, dynamic>.from(row);
        return RiderSettlementRow(
          id: map['id']?.toString() ?? '',
          type: map['type']?.toString() ?? '',
          amount: (map['amount'] as num?)?.toInt() ?? 0,
          note: map['note']?.toString() ?? '',
          settledAt: DateTime.tryParse(map['settledAt']?.toString() ?? ''),
        );
      }).toList();
    }

    return RiderEarningsSnapshot(
      today: RiderCollectionPeriod.fromJson(
        data['today'] as Map<String, dynamic>?,
      ),
      week: RiderCollectionPeriod.fromJson(
        data['week'] as Map<String, dynamic>?,
      ),
      month: RiderCollectionPeriod.fromJson(
        data['month'] as Map<String, dynamic>?,
      ),
      lifetime: RiderCollectionPeriod.fromJson(
        data['lifetime'] as Map<String, dynamic>?,
      ),
      todayOrders: mapOrders(data['todayOrders']),
      yesterdayOrders: mapOrders(data['yesterdayOrders']),
      weekOrders: mapOrders(data['weekOrders']),
      monthOrders: mapOrders(data['monthOrders']),
      cashHeldOrders: mapOrders(data['cashHeldOrders']),
      remittanceSettlements: mapSettlements(data['remittanceSettlements']),
      payoutSettlements: mapSettlements(data['payoutSettlements']),
      recentSettlements: mapSettlements(data['recentSettlements']),
    );
  }
}
