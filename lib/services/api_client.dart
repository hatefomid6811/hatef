import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiClient {
  final String baseUrl = 'http://10.0.2.2:8000';
  static final _storage = const FlutterSecureStorage();

  Future<String?> getToken() async =>
      await _storage.read(key: 'auth_token');

  Future<Map<String, String>> _getHeaders({String? idempotencyKey}) async {
    final token = await _storage.read(key: 'auth_token');
    final tenantId = await _storage.read(key: 'tenant_id') ?? 'hatef';
    
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'X-Tenant-ID': tenantId,
    };

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      headers['X-Idempotency-Key'] = idempotencyKey;
    }

    return headers;
  }

  Future<Map<String, String>> headers() => _getHeaders();

  Future<dynamic> get(String endpoint) async {
    final headers = await _getHeaders();
    final response = await http.get(Uri.parse('$baseUrl$endpoint'), headers: headers);
    return _handleResponse(response);
  }

  Future<dynamic> post(String endpoint, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: headers,
      body: jsonEncode(data),
    );
    return _handleResponse(response);
  }

  Future<dynamic> requestWithIdempotency({
    required String endpoint,
    required String method,
    required Map<String, dynamic> data,
    required String idempotencyKey,
  }) async {
    final headers = await _getHeaders(idempotencyKey: idempotencyKey);
    final url = Uri.parse('$baseUrl$endpoint');
    http.Response response;

    switch (method.toUpperCase()) {
      case 'PUT':
        response = await http.put(url, headers: headers, body: jsonEncode(data));
        break;
      case 'DELETE':
        response = await http.delete(url, headers: headers, body: jsonEncode(data));
        break;
      case 'POST':
      default:
        response = await http.post(url, headers: headers, body: jsonEncode(data));
        break;
    }

    return _handleResponse(response);
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } else {
      throw Exception('خطای شبکه: کد status ${response.statusCode} - ${response.body}');
    }
  }
}
