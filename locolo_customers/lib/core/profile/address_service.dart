import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import 'address_store.dart';

class AddressService {
  AddressService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, String>> _headers() async {
    final deviceId = await DeviceIdStore.get();
    return {
      'Content-Type': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  Future<List<CustomerAddress>> fetchAddresses() async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/addresses')
        .replace(queryParameters: {'deviceId': deviceId});

    final response = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to load addresses'
            : 'Failed to load addresses',
      );
    }

    return _mapList(decoded['data']?['addresses']);
  }

  Future<List<CustomerAddress>> syncAddresses(
    List<CustomerAddress> addresses,
  ) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/addresses');

    final response = await _client
        .put(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'addresses': addresses.map((row) => row.toJson()).toList(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to sync addresses'
            : 'Failed to sync addresses',
      );
    }

    return _mapList(decoded['data']?['addresses']);
  }

  Future<List<CustomerAddress>> upsert(CustomerAddress address) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/addresses');

    final response = await _client
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'address': address.toJson(),
          }),
        )
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to save address'
            : 'Failed to save address',
      );
    }

    return _mapList(decoded['data']?['addresses']);
  }

  Future<List<CustomerAddress>> setDefault(String addressId) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/customers/addresses/$addressId/default',
    ).replace(queryParameters: {'deviceId': deviceId});

    final response = await _client
        .patch(uri, headers: await _headers())
        .timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to set default address'
            : 'Failed to set default address',
      );
    }

    return _mapList(decoded['data']?['addresses']);
  }

  Future<List<CustomerAddress>> remove(String addressId) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/customers/addresses/$addressId',
    ).replace(queryParameters: {'deviceId': deviceId});

    final response = await _client
        .delete(uri, headers: await _headers())
        .timeout(const Duration(seconds: 8));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? 'Failed to remove address'
            : 'Failed to remove address',
      );
    }

    return _mapList(decoded['data']?['addresses']);
  }

  List<CustomerAddress> _mapList(dynamic rows) {
    return (rows as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => CustomerAddress.fromJson(Map<String, dynamic>.from(row)))
        .where((row) => row.id.isNotEmpty && row.line1.isNotEmpty)
        .toList();
  }
}
