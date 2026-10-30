import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';
import '../config/device_id_store.dart';
import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';
import '../mock/enquiry_mock_data.dart';
import '../profile/profile_store.dart';
import '../utils/phone_validation.dart';

class EnquiryService {
  EnquiryService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, String>> _headers({bool json = true}) async {
    final deviceId = await DeviceIdStore.get();
    return {
      if (json) 'Content-Type': 'application/json',
      'X-Device-Id': deviceId,
    };
  }

  ({String name, String mobile}) _contactFromProfile({
    String? customerName,
    String? customerMobile,
  }) {
    final profile = ProfileStore.instance;
    final name = (customerName ?? profile.name).trim();
    final mobileRaw = customerMobile ?? profile.mobile;
    final mobile = PhoneValidation.isValidIndianMobile(mobileRaw)
        ? PhoneValidation.normalizeIndianMobile(mobileRaw)
        : '';
    return (
      name: name.length >= 2 ? name : 'Customer',
      mobile: mobile,
    );
  }

  Map<String, dynamic>? _dataMap(dynamic decoded) {
    if (decoded is! Map) return null;
    final data = decoded['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return null;
  }

  dynamic _decodeBody(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  Never _rethrowRequestError(
    Object error, {
    String? fallback,
  }) {
    final s = AppStrings(LocaleController.instance.language);
    final message = error.toString();
    if (message.contains('No backend reachable')) {
      throw Exception(s.laneCartServerNotReachableWifiHint);
    }
    if (error is SocketException ||
        error is HttpException ||
        message.contains('TimeoutException') ||
        message.contains('timed out')) {
      throw Exception(s.connectionFailedCheckWifiBackend);
    }
    throw Exception(message.replaceFirst('Exception: ', '').trim().isEmpty
        ? (fallback ?? s.requestFailedFallback)
        : message.replaceFirst('Exception: ', ''));
  }

  Future<T> _withBackend<T>(Future<T> Function() action) async {
    try {
      await ApiConfig.resolve(force: true);
      return await action();
    } catch (error) {
      _rethrowRequestError(error);
    }
  }

  MediaType _photoContentType(String localPath) {
    final lower = localPath.toLowerCase();
    if (lower.endsWith('.png')) {
      return MediaType('image', 'png');
    }
    if (lower.endsWith('.webp')) {
      return MediaType('image', 'webp');
    }
    return MediaType('image', 'jpeg');
  }

  String _photoFilename(String localPath) {
    final normalized = localPath.replaceAll('\\', '/');
    final name = normalized.split('/').last.trim();
    return name.isNotEmpty ? name : 'enquiry-photo.jpg';
  }

  Future<List<EnquiryItem>> fetchEnquiries() async {
    return _withBackend(() async {
      final deviceId = await DeviceIdStore.get();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/enquiries')
          .replace(queryParameters: {'deviceId': deviceId});

      final response = await _client
          .get(uri, headers: await _headers())
          .timeout(const Duration(seconds: 12));
      final decoded = _decodeBody(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final s = AppStrings(LocaleController.instance.language);
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? s.failedToLoadEnquiries
              : s.failedToLoadEnquiries,
        );
      }

      final data = _dataMap(decoded);
      return (data?['enquiries'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((row) => _mapEnquiry(Map<String, dynamic>.from(row)))
          .toList();
    });
  }

  Future<EnquiryItem> fetchEnquiry(String id) async {
    return _withBackend(() async {
      final deviceId = await DeviceIdStore.get();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/enquiries/$id')
          .replace(queryParameters: {'deviceId': deviceId});

      final response = await _client
          .get(uri, headers: await _headers())
          .timeout(const Duration(seconds: 12));
      final decoded = _decodeBody(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final s = AppStrings(LocaleController.instance.language);
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? s.failedToLoadEnquiry
              : s.failedToLoadEnquiry,
        );
      }

      final data = _dataMap(decoded);
      final row = Map<String, dynamic>.from(
        data?['enquiry'] as Map? ?? {},
      );
      return _mapEnquiry(row);
    });
  }

  /// Uploads a local photo and returns the server `photoUrl` path.
  Future<String> uploadPhoto(String localPath) async {
    return _withBackend(() async {
      final deviceId = await DeviceIdStore.get();
      final file = File(localPath);
      if (!await file.exists()) {
        throw Exception(
          AppStrings(LocaleController.instance.language).photoFileNotFound,
        );
      }

      final uri =
          Uri.parse('${ApiConfig.baseUrl}/api/customers/enquiries/photo');
      final request = http.MultipartRequest('POST', uri);
      request.headers['X-Device-Id'] = deviceId;
      request.fields['deviceId'] = deviceId;
      request.files.add(
        await http.MultipartFile.fromPath(
          'photo',
          localPath,
          filename: _photoFilename(localPath),
          contentType: _photoContentType(localPath),
        ),
      );

      final streamed =
          await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      final decoded = _decodeBody(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final s = AppStrings(LocaleController.instance.language);
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? s.failedToUploadPhoto
              : s.failedToUploadPhotoCode(response.statusCode),
        );
      }

      final data = _dataMap(decoded);
      final photoUrl = data?['photoUrl']?.toString();
      if (photoUrl == null || photoUrl.trim().isEmpty) {
        throw Exception(
          AppStrings(LocaleController.instance.language)
              .uploadSucceededPhotoUrlMissing,
        );
      }
      return photoUrl.trim();
    });
  }

  Future<EnquiryItem> submitEnquiry({
    required String productName,
    required String description,
    required String market,
    required String photoUrl,
    String? customerName,
    String? customerMobile,
  }) async {
    return _withBackend(() async {
      final deviceId = await DeviceIdStore.get();
      final contact = _contactFromProfile(
        customerName: customerName,
        customerMobile: customerMobile,
      );
      if (contact.mobile.isEmpty) {
        throw Exception(
          AppStrings(LocaleController.instance.language)
              .saveValidMobileBeforeEnquiry,
        );
      }
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/customers/enquiries');

      final response = await _client
          .post(
            uri,
            headers: await _headers(),
            body: jsonEncode({
              'deviceId': deviceId,
              'productName': productName,
              'description': description,
              'market': market.split(',').first.trim(),
              'photoUrl': photoUrl,
              'customerName': contact.name,
              'customerMobile': contact.mobile,
            }),
          )
          .timeout(const Duration(seconds: 20));

      final decoded = _decodeBody(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final s = AppStrings(LocaleController.instance.language);
        throw Exception(
          decoded is Map
              ? decoded['message']?.toString() ?? s.failedToSubmitEnquiry
              : s.failedToSubmitEnquiryCode(response.statusCode),
        );
      }

      final data = _dataMap(decoded);
      final row = Map<String, dynamic>.from(
        data?['enquiry'] as Map? ?? {},
      );
      if (row.isEmpty) {
        throw Exception(
          AppStrings(LocaleController.instance.language)
              .enquirySavedResponseIncomplete,
        );
      }
      return _mapEnquiry(
        row,
        fallbackDescription: description,
        market: market,
      );
    });
  }

  EnquiryItem _mapEnquiry(
    Map<String, dynamic> json, {
    String? fallbackDescription,
    String? market,
  }) {
    final statusName = json['status']?.toString() ?? 'searching';
    final status = switch (statusName) {
      'found' => EnquiryStatus.found,
      'not_found' || 'notFound' => EnquiryStatus.notFound,
      _ => EnquiryStatus.searching,
    };

    final updates = (json['updates'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) {
          final map = Map<String, dynamic>.from(row);
          return EnquiryUpdate(
            title: map['title']?.toString() ??
                AppStrings(LocaleController.instance.language)
                    .genericUpdateLabel,
            note: map['detail']?.toString() ??
                map['note']?.toString() ??
                '',
            at: DateTime.tryParse(map['at']?.toString() ?? '') ??
                DateTime.now(),
          );
        })
        .toList();

    final photo = json['photoUrl']?.toString();
    return EnquiryItem(
      id: json['id']?.toString() ??
          json['enquiryNumber']?.toString() ??
          'ENQ',
      productName: json['productName']?.toString() ?? 'Product enquiry',
      description:
          json['description']?.toString() ?? fallbackDescription ?? '',
      status: status,
      submittedAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
              DateTime.now(),
      market: json['market']?.toString() ?? market ?? 'Aminabad',
      photoPath: (photo != null && photo.isNotEmpty)
          ? ApiConfig.resolveMediaUrl(photo) ?? photo
          : null,
      responseNote: json['responseNote']?.toString(),
      updates: updates,
      orderPrice: (json['orderPrice'] as num?)?.toInt(),
      orderMatchNote: json['orderMatchNote']?.toString(),
    );
  }
}
