import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../profile/profile_store.dart';

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.ticketNumber,
    required this.message,
    required this.status,
    this.adminNote = '',
    this.createdAt,
  });

  final String id;
  final String ticketNumber;
  final String message;
  final String status;
  final String adminNote;
  final DateTime? createdAt;

  bool get isResolved => status == 'resolved';

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: json['id']?.toString() ?? '',
      ticketNumber: json['ticketNumber']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      status: json['status']?.toString() ?? 'open',
      adminNote: json['adminNote']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
    );
  }
}

class SupportService {
  SupportService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, String>> _headers(String deviceId) async => {
        'Content-Type': 'application/json',
        'X-Device-Id': deviceId,
      };

  Future<Map<String, dynamic>> sendMessage({
    required String message,
    String? email,
  }) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final profile = ProfileStore.instance;
    final uri =
        Uri.parse('${ApiConfig.baseUrl}/api/customers/support-messages');

    final response = await _client
        .post(
          uri,
          headers: await _headers(deviceId),
          body: jsonEncode({
            'deviceId': deviceId,
            'message': message,
            'email': email ?? '',
            'customerName':
                profile.isSignedIn ? profile.name : 'Customer',
            'customerMobile':
                profile.isSignedIn ? profile.mobile : '',
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to send message'
            : 'Failed to send message',
      );
    }

    return Map<String, dynamic>.from(
      decoded['data']?['ticket'] as Map? ?? {},
    );
  }

  Future<List<SupportTicket>> fetchMyTickets() async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/customers/support-messages',
    ).replace(queryParameters: {'deviceId': deviceId, 'limit': '50'});

    final response = await _client
        .get(uri, headers: await _headers(deviceId))
        .timeout(const Duration(seconds: 10));

    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to load tickets'
            : 'Failed to load tickets',
      );
    }

    final raw = decoded['data']?['tickets'] as List<dynamic>? ?? [];
    return raw
        .whereType<Map>()
        .map((row) => SupportTicket.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }
}
