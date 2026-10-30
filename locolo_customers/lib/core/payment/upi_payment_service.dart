import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../profile/profile_store.dart';

class UpiMerchantConfig {
  const UpiMerchantConfig({
    required this.merchantVpa,
    required this.merchantName,
  });

  final String merchantVpa;
  final String merchantName;

  factory UpiMerchantConfig.fromJson(Map<String, dynamic> json) {
    return UpiMerchantConfig(
      merchantVpa: json['merchantVpa']?.toString() ?? '',
      merchantName: json['merchantName']?.toString() ?? 'Lane Cart',
    );
  }
}

class UpiPaymentIntent {
  const UpiPaymentIntent({
    required this.transactionId,
    required this.amountInr,
    required this.customerVpa,
    required this.merchantVpa,
    required this.merchantName,
    required this.upiPayUri,
    required this.launchUris,
  });

  final String transactionId;
  final int amountInr;
  final String customerVpa;
  final String merchantVpa;
  final String merchantName;
  final String upiPayUri;
  final List<String> launchUris;

  factory UpiPaymentIntent.fromJson(Map<String, dynamic> json) {
    final request = (json['request'] as Map?)?.cast<String, dynamic>() ?? {};
    final uris = <String>[];
    final launch = json['launchUris'];
    if (launch is List) {
      for (final row in launch) {
        final value = row?.toString().trim() ?? '';
        if (value.isNotEmpty) uris.add(value);
      }
    }
    final payUri = json['upiPayUri']?.toString().trim() ?? '';
    if (payUri.isNotEmpty && !uris.contains(payUri)) {
      uris.add(payUri);
    }
    return UpiPaymentIntent(
      transactionId: request['transactionId']?.toString() ?? '',
      amountInr: (request['amountInr'] as num?)?.toInt() ?? 0,
      customerVpa: request['customerVpa']?.toString() ?? '',
      merchantVpa: request['merchantVpa']?.toString() ?? '',
      merchantName: request['merchantName']?.toString() ?? 'Lane Cart',
      upiPayUri: payUri,
      launchUris: uris,
    );
  }
}

class UpiPaymentService {
  UpiPaymentService();

  Future<Map<String, String>> _headers() async {
    final deviceId = await DeviceIdStore.get();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  Future<UpiPaymentIntent> createRequest({
    required String customerVpa,
    required int amountInr,
    required String upiAppId,
    required String upiAppName,
  }) async {
    await ApiConfig.resolve();
    final headers = await _headers();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/customers/payments/upi-request'),
          headers: headers,
          body: jsonEncode({
            'customerVpa': customerVpa,
            'customerMobile': ProfileStore.instance.mobile,
            'amountInr': amountInr,
            'upiAppId': upiAppId,
            'upiAppName': upiAppName,
          }),
        )
        .timeout(const Duration(seconds: 12));

    final body = jsonDecode(response.body);
    if (response.statusCode >= 400 || body is! Map || body['success'] != true) {
      final message = body is Map
          ? (body['message']?.toString() ?? 'Could not start UPI payment')
          : 'Could not start UPI payment';
      throw Exception(message);
    }

    final data = (body['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final intent = UpiPaymentIntent.fromJson(data);
    if (intent.transactionId.isEmpty || intent.upiPayUri.isEmpty) {
      throw Exception('Invalid UPI payment response from server');
    }
    return intent;
  }

  Future<UpiMerchantConfig> fetchMerchantConfig() async {
    await ApiConfig.resolve();
    final headers = await _headers();
    final response = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/customers/payments/upi-config'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 10));

    final body = jsonDecode(response.body);
    if (response.statusCode >= 400 || body is! Map || body['success'] != true) {
      final message = body is Map
          ? (body['message']?.toString() ?? 'Shop UPI is not configured')
          : 'Shop UPI is not configured';
      throw Exception(message);
    }

    final data = (body['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final config = UpiMerchantConfig.fromJson(data);
    if (config.merchantVpa.isEmpty) {
      throw Exception('Shop UPI is not configured');
    }
    return config;
  }

  Future<void> confirmCustomerPaid(String transactionId) async {
    await ApiConfig.resolve();
    final headers = await _headers();
    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/customers/payments/upi-confirm'),
          headers: headers,
          body: jsonEncode({'transactionId': transactionId}),
        )
        .timeout(const Duration(seconds: 10));

    final body = jsonDecode(response.body);
    if (response.statusCode >= 400 || body is! Map || body['success'] != true) {
      final message = body is Map
          ? (body['message']?.toString() ?? 'Could not confirm UPI payment')
          : 'Could not confirm UPI payment';
      throw Exception(message);
    }
  }
}
