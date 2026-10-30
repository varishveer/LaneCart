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
      return await action();
    } on ApiException {
      rethrow;
    } on StateError catch (e) {
      throw ApiException(e.message);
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
    try {
      ApiConfig.reset();
      await ApiConfig.resolve(force: true);
      return await action();
    } on ApiException {
      rethrow;
    } catch (_) {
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

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    String? token,
  }) {
    return _guard(() async {
      final response = await _client
          .delete(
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

  Future<Map<String, dynamic>> patchMultipart(
    String path, {
    String? fileField,
    String? filePath,
    List<String>? filePaths,
    String fileListField = 'productPhotos',
    Map<String, String> fields = const {},
    String? token,
  }) {
    return _guard(() async {
      final request = http.MultipartRequest('PATCH', _uri(path));
      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields.addAll(fields);

      Future<http.MultipartFile> buildFile(String path) async {
        final lower = path.toLowerCase();
        final contentType = lower.endsWith('.png')
            ? MediaType('image', 'png')
            : lower.endsWith('.webp')
                ? MediaType('image', 'webp')
                : MediaType('image', 'jpeg');

        return http.MultipartFile.fromPath(
          filePaths != null ? fileListField : fileField!,
          path,
          contentType: contentType,
        );
      }

      if (filePaths != null && filePaths.isNotEmpty) {
        for (final path in filePaths) {
          request.files.add(await buildFile(path));
        }
      } else if (filePath != null && fileField != null) {
        request.files.add(await buildFile(filePath));
      }

      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    List<String>? filePaths,
    String fileListField = 'productPhotos',
    /// Named files with different field names, e.g. shopPhoto + paymentQr.
    Map<String, String>? files,
    String? token,
  }) {
    return _guard(() async {
      final request = http.MultipartRequest('POST', _uri(path));
      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields.addAll(fields);

      MediaType contentTypeFor(String path) {
        final lower = path.toLowerCase();
        if (lower.endsWith('.png')) return MediaType('image', 'png');
        if (lower.endsWith('.webp')) return MediaType('image', 'webp');
        return MediaType('image', 'jpeg');
      }

      Future<http.MultipartFile> buildFile(String field, String path) {
        return http.MultipartFile.fromPath(
          field,
          path,
          contentType: contentTypeFor(path),
        );
      }

      if (files != null && files.isNotEmpty) {
        for (final entry in files.entries) {
          request.files.add(await buildFile(entry.key, entry.value));
        }
      } else if (filePaths != null && filePaths.isNotEmpty) {
        for (final path in filePaths) {
          request.files.add(await buildFile(fileListField, path));
        }
      } else if (filePath != null && fileField != null) {
        request.files.add(await buildFile(fileField, filePath));
      }

      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    });
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(response.body);
      data = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'message': 'Unexpected response'};
    } catch (_) {
      throw ApiException(
        'Unable to reach server. Check backend connection.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        data['message']?.toString() ?? 'Request failed',
        statusCode: response.statusCode,
      );
    }

    return data;
  }
}
