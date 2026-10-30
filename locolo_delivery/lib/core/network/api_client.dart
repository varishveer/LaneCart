import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      await ApiConfig.resolve();
    } on StateError catch (error) {
      throw ApiException(error.message);
    }

    try {
      return await action();
    } on ApiException {
      rethrow;
    } on StateError catch (error) {
      throw ApiException(error.message);
    } on SocketException catch (_) {
      return _retryAfterReconnect(action);
    } on HttpException catch (_) {
      return _retryAfterReconnect(action);
    } on http.ClientException catch (_) {
      return _retryAfterReconnect(action);
    } on TimeoutException catch (_) {
      return _retryAfterReconnect(action);
    }
  }

  Future<T> _retryAfterReconnect<T>(Future<T> Function() action) async {
    ApiConfig.reset();
    try {
      await ApiConfig.resolve(force: true);
    } on StateError catch (error) {
      throw ApiException(error.message);
    }

    try {
      return await action();
    } on ApiException {
      rethrow;
    } on StateError catch (error) {
      throw ApiException(error.message);
    } on SocketException {
      throw _connectionError();
    } on HttpException {
      throw _connectionError();
    } on http.ClientException {
      throw _connectionError();
    } on TimeoutException {
      throw _connectionError();
    }
  }

  ApiException _connectionError() {
    return ApiException(
      'Cannot reach server. Tried: ${ApiConfig.candidates.join(', ')}. '
      'Make sure backend is running and phone is on the same Wi‑Fi as the PC.',
    );
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _guard(() async {
      final response = await _client
          .post(
            _uri(path),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body ?? {}),
          )
          .timeout(const Duration(seconds: 20));
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    String? token,
  }) {
    return _guard(() async {
      final response = await _client
          .get(
            _uri(path),
            headers: {
              'Accept': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 20));
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) {
    return _guard(() async {
      final response = await _client
          .patch(
            _uri(path),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body ?? {}),
          )
          .timeout(const Duration(seconds: 20));
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required String filePath,
    String? token,
  }) {
    return _guard(() async {
      final request = http.MultipartRequest('POST', _uri(path));
      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields.addAll(fields);

      final lower = filePath.toLowerCase();
      final contentType = lower.endsWith('.png')
          ? MediaType('image', 'png')
          : lower.endsWith('.webp')
              ? MediaType('image', 'webp')
              : MediaType('image', 'jpeg');

      request.files.add(
        await http.MultipartFile.fromPath(
          fileField,
          filePath,
          contentType: contentType,
        ),
      );

      final streamed =
          await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> patchMultipart(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required String filePath,
    String? token,
  }) {
    return _guard(() async {
      final request = http.MultipartRequest('PATCH', _uri(path));
      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields.addAll(fields);

      final lower = filePath.toLowerCase();
      final contentType = lower.endsWith('.png')
          ? MediaType('image', 'png')
          : lower.endsWith('.webp')
              ? MediaType('image', 'webp')
              : MediaType('image', 'jpeg');

      request.files.add(
        await http.MultipartFile.fromPath(
          fileField,
          filePath,
          contentType: contentType,
        ),
      );

      final streamed =
          await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    });
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      body = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'data': decoded};
    } catch (_) {
      throw ApiException(
        'Invalid server response (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body['message']?.toString() ??
          body['error']?.toString() ??
          'Request failed (${response.statusCode})';
      throw ApiException(message, statusCode: response.statusCode);
    }

    if (body['success'] == false) {
      throw ApiException(
        body['message']?.toString() ?? 'Request failed',
        statusCode: response.statusCode,
      );
    }

    return body;
  }
}
