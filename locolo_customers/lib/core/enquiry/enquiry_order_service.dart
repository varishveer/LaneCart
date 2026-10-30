import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';
import '../mock/enquiry_mock_data.dart';
import '../profile/profile_store.dart';
import '../utils/phone_validation.dart';
import 'enquiry_order_store.dart';

class EnquiryOrderService {
  EnquiryOrderService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, String>> _headers() async {
    final deviceId = await DeviceIdStore.get();
    return {
      'Content-Type': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  Future<List<EnquiryOrder>> fetchOrders() async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/enquiry-orders')
        .replace(queryParameters: {'deviceId': deviceId});

    final response = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final s = AppStrings(LocaleController.instance.language);
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? s.failedToLoadEnquiryOrders
            : s.failedToLoadEnquiryOrders,
      );
    }

    return (decoded['data']?['orders'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => _mapOrder(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<EnquiryOrder> place({
    required EnquiryItem enquiry,
    required int quantity,
    String? customerName,
    String? customerMobile,
    String? deliveryNote,
  }) async {
    await ApiConfig.resolve();
    final deviceId = await DeviceIdStore.get();
    final profile = ProfileStore.instance;
    final name = (customerName ?? profile.name).trim();
    final mobileRaw = customerMobile ?? profile.mobile;
    final mobile = PhoneValidation.isValidIndianMobile(mobileRaw)
        ? PhoneValidation.normalizeIndianMobile(mobileRaw)
        : '';
    if (name.length < 2 || mobile.isEmpty) {
      throw Exception(
        AppStrings(LocaleController.instance.language)
            .addNameValidMobileToPlaceOrder,
      );
    }
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/enquiry-orders');

    final response = await _client
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode({
            'deviceId': deviceId,
            'enquiryId': enquiry.id,
            'quantity': quantity,
            'customerName': name,
            'customerMobile': mobile,
            'deliveryNote': deliveryNote ?? '',
          }),
        )
        .timeout(const Duration(seconds: 12));

    final decoded = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final s = AppStrings(LocaleController.instance.language);
      throw Exception(
        decoded is Map
            ? decoded['message']?.toString() ?? s.failedToPlaceEnquiryOrder
            : s.failedToPlaceEnquiryOrder,
      );
    }

    return _mapOrder(
      Map<String, dynamic>.from(decoded['data']?['order'] as Map? ?? {}),
    );
  }

  EnquiryOrder _mapOrder(Map<String, dynamic> json) {
    final photo = json['photoUrl']?.toString();
    return EnquiryOrder(
      id: json['orderNumber']?.toString() ??
          json['id']?.toString() ??
          'EO-1',
      enquiryId: json['enquiryId']?.toString() ?? '',
      enquiryNumber: json['enquiryNumber']?.toString(),
      productName: json['productName']?.toString() ?? 'Enquiry product',
      price: (json['price'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt().clamp(1, 99) ?? 1,
      market: json['market']?.toString() ?? 'Aminabad',
      placedAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
              DateTime.now(),
      photoPath: (photo != null && photo.isNotEmpty)
          ? ApiConfig.resolveMediaUrl(photo) ?? photo
          : null,
      customerName: json['customerName']?.toString(),
      customerMobile: json['customerMobile']?.toString(),
      deliveryNote: json['deliveryNote']?.toString(),
      status: json['status']?.toString() ?? 'placed',
    );
  }
}
