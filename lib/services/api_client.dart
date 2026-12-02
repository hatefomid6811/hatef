import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.statusCode, this.body);
  final int statusCode;
  final dynamic body;
  @override
  String toString() => 'ApiException($statusCode): $body';
}

class TenantNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

class ApiClient {
  ApiClient._();

  static String baseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static String? token;
  static String? tenantId;

  static final TenantNotifier tenantChanges = TenantNotifier();

  static const Duration _timeout = Duration(seconds: 30);

  static Map<String, String> headers() {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (tenantId != null && tenantId!.isNotEmpty) h['X-Tenant-ID'] = tenantId!;
    if (token != null && token!.isNotEmpty) h['Authorization'] = 'Bearer $token';
    return h;
  }

  static Future<void> init() async {
    try {
      token = await _storage.read(key: 'auth_token');
      tenantId = await _storage.read(key: 'tenant_id');
    } catch (_) {}
    tenantId ??= 'hatef';
  }

  static Future<String?> getToken() async {
    if (token == null) {
      try {
        token = await _storage.read(key: 'auth_token');
      } catch (_) {}
    }
    return token;
  }

  static Future<void> setToken(String? value) async {
    token = value;
    try {
      if (value == null || value.isEmpty) {
        await _storage.delete(key: 'auth_token');
      } else {
        await _storage.write(key: 'auth_token', value: value);
      }
    } catch (_) {}
  }

  static Future<void> clearToken() => setToken(null);

  static Future<void> setTenantId(String? value) async {
    tenantId = value;
    try {
      if (value == null || value.isEmpty) {
        await _storage.delete(key: 'tenant_id');
      } else {
        await _storage.write(key: 'tenant_id', value: value);
      }
    } catch (_) {}
    tenantChanges.notify();
  }

  static Uri _uri(String endpoint) {
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$baseUrl$path');
  }

  static dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (text.isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      return text;
    }
  }

  static Future<dynamic> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(_timeout);
      final body = _decode(response);
      if (response.statusCode >= 400) {
        if (body is Map) return body;
        return {'error': 'HTTP ${response.statusCode}', 'status': response.statusCode};
      }
      return body;
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  static Future<dynamic> get(String endpoint, {bool auth = true}) {
    return _send(() => http.get(_uri(endpoint), headers: headers()));
  }

  static Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> data, {
    bool auth = true,
  }) {
    return _send(() => http.post(
          _uri(endpoint),
          headers: headers(),
          body: jsonEncode(data),
        ));
  }

  static Future<dynamic> put(
    String endpoint,
    Map<String, dynamic> data, {
    bool auth = true,
  }) {
    return _send(() => http.put(
          _uri(endpoint),
          headers: headers(),
          body: jsonEncode(data),
        ));
  }

  static Future<dynamic> requestWithIdempotency({
    required String endpoint,
    required String method,
    dynamic data,
    String? idempotencyKey,
  }) {
    final h = headers();
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      h['Idempotency-Key'] = idempotencyKey;
    }
    final body = data == null ? null : jsonEncode(data);
    final < = method.toUpperCase();
    return _send(() {
      switch (m) {
        case 'PUT':
          return http.put(_uri(endpoint), headers: h, body: body);
        case 'PATCH':
          return http.patch(_uri(endpoint), headers: h, body: body);
        case 'DELETE':
          return http.delete(_uri(endpoint), headers: h, body: body);
        case 'GET':
          return http.get(_uri(endpoint), headers: h);
        default:
          return http.post(_uri(endpoint), headers: h, body: body);
      }
    });
  }

  static Future<dynamic> uploadMultipart(
    String endpoint, {
    Map<String, dynamic> fields = const <String, dynamic>{},
    Map<String, dynamic>? files,
    String fileFieldKey = 'file',
  }) async {
    try {
      final request = http.MultipartRequest('POST', _uri(endpoint));
      final h = headers()..remove('Content-Type');
      request.headers.addAll(h);
      fields.forEach((k, v) {
        if (v != null) request.fields[k] = v.toString();
      });
      if (files != null) {
        for (final entry in files.entries) {
          final value = entry.value;
          if (value == null) continue;
          if (value is String) {
            request.files.add(await http.MultipartFile.fromPath(entry.key, value));
          } else if (value is Uint8List) {
            request.files.add(
              http.MultipartFile.fromBytes(entry.key, value, filename: entry.key),
            );
          } else if (value is List<int>) {
            request.files.add(
              http.MultipartFile.fromBytes(entry.key, value, filename: entry.key),
            );
          }
        }
      }
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  static Future<dynamic> requestOtp(String phone) {
    return post('/api/v1/auth/request-otp/', {'phone': phone}, auth: false);
  }

  static Future<dynamic> verifyOtp(String phone, String code) async {
    final result = await post(
      '/api/v1/auth/verify-otp/',
      {'phone': phone, 'code': code},
      auth: false,
    );
    if (result is Map && result['token'] is String) {
      await setToken(result['token'] as String);
    }
    return result;
  }

  static Future<dynamic> switchTenant(dynamic id) async {
    final result = await post('/api/v1/tenants/switch/', {'tenant_id': id});
    if (result is Map && result['token'] is String) {
      await setToken(result['token'] as String);
    }
    await setTenantId(id?.toString());
    return result;
  }

  static Future<List<dynamic>> authorizedSchools() async {
    final result = await get('/api/v1/tenants/authorized-schools/');
    if (result is List) return result;
    if (result is Map && result['results'] is List) {
      return result['results'] as List;
    }
    return <dynamic>[];
  }

  static Future<dynamic> getActiveUrgentNews() => get('/api/v1/urgent-news/active/');

  static Future<dynamic> getUnreadUrgentNews() => get('/api/v1/urgent-news/unread/');

  static Future<dynamic> markUrgentNewsAsRead() {
    return post('/api/v1/urgent-news/mark-read/', const <String, dynamic>{});
  }

  static Future<bool> submitSubscriptionRequest({
    required String applicantName,
    required String nationalId,
    required String phone,
    required String schoolName,
    required String kind,
  }) async {
    final result = await post(
      '/api/tenants/register-subscription/',
      {
        'applicant_name': applicantName,
        'national_id': nationalId,
        'phone': phone,
        'school_name': schoolName,
        'kind': kind,
      },
      auth: false,
    );
    return result is Map && !result.containsKey('error');
  }
}
