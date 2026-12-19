// ==============================================================================
// سرویس پنل همکار (بازاریاب) — اتصال واقعی به API بک‌اند هاتف
// مسیر در پروژه: hatef_mobile/lib/services/marketer_api.dart
//
// این فایل کاملاً مستقل است و به ساختار داخلی ApiClient وابسته نیست؛
// آدرس پایه از --dart-define=API_BASE خوانده می‌شود.
// ==============================================================================

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// آدرس پایه سرور؛ در بیلد با --dart-define=API_BASE=https://... قابل تغییر است.
const String kApiBase = String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://api.hatefap.ir',
);

class MarketerApiException implements Exception {
  MarketerApiException(this.message, {this.statusCode, this.fieldErrors = const {}});

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  @override
  String toString() => message;
}

class MarketerApi {
  MarketerApi._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _tokenKey = 'marketer_token';

  // ---------------------------------------------------------------------------
  // توکن همکار
  // ---------------------------------------------------------------------------
  static Future<String?> readToken() => _storage.read(key: _tokenKey);

  static Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  static Future<void> clearToken() => _storage.delete(key: _tokenKey);

  static Future<bool> hasToken() async {
    final token = await readToken();
    return token != null && token.isNotEmpty;
  }

  // ---------------------------------------------------------------------------
  // زیرساخت درخواست
  // ---------------------------------------------------------------------------
  static Future<Map<String, String>> _headers({bool withToken = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      'X-Tenant-ID': 'hatef',
    };
    if (withToken) {
      final token = await readToken();
      if (token != null && token.isNotEmpty) {
        headers['X-Marketer-Token'] = token;
      }
    }
    return headers;
  }

  static Uri _uri(String path) => Uri.parse('$kApiBase$path');

  static dynamic _decode(http.Response response) {
    dynamic body;
    if (response.bodyBytes.isNotEmpty) {
      try {
        body = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        body = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    throw _toException(response.statusCode, body);
  }

  static MarketerApiException _toException(int statusCode, dynamic body) {
    final errors = <String, String>{};
    String message = 'خطا در ارتباط با سرور (کد $statusCode)';

    if (body is Map) {
      if (body['detail'] is String) {
        message = body['detail'] as String;
      }
      for (final entry in body.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (key == 'detail' || key == 'non_field_errors') continue;
        if (value is List && value.isNotEmpty) {
          errors[key] = value.first.toString();
        } else if (value is String) {
          errors[key] = value;
        }
      }
      if (body['non_field_errors'] is List &&
          (body['non_field_errors'] as List).isNotEmpty) {
        message = (body['non_field_errors'] as List).first.toString();
      }
    }
    return MarketerApiException(message, statusCode: statusCode, fieldErrors: errors);
  }

  static Future<dynamic> _get(String path, {bool withToken = true}) async {
    final response = await http.get(
      _uri(path),
      headers: await _headers(withToken: withToken),
    );
    return _decode(response);
  }

  static Future<dynamic> _post(
    String path,
    Map<String, dynamic> data, {
    bool withToken = true,
  }) async {
    final response = await http.post(
      _uri(path),
      headers: await _headers(withToken: withToken),
      body: jsonEncode(data),
    );
    return _decode(response);
  }

  static Future<dynamic> _patch(String path, Map<String, dynamic> data) async {
    final response = await http.patch(
      _uri(path),
      headers: await _headers(),
      body: jsonEncode(data),
    );
    return _decode(response);
  }

  // ---------------------------------------------------------------------------
  // ثبت‌نام همکار (مودال اجباری اولین ورود)
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String nationalId,
    required String birthDate,
    required String mobile,
    required String secondaryMobile,
    required String province,
    required String city,
    required String address,
  }) async {
    final result = await _post(
      '/api/v1/marketers/register/',
      {
        // --- قرارداد جدید پنل همکار ---
        'first_name': firstName,
        'last_name': lastName,
        'national_id': nationalId,
        'birth_date': birthDate,
        'mobile': mobile,
        'secondary_mobile': secondaryMobile,
        'province': province,
        'city': city,
        'address': address,
      },
      withToken: false,
    );
    final map = Map<String, dynamic>.from(result as Map);
    final profile = map['marketer'];
    final token = map['access_token'];
    if (profile is! Map ||
        !RegExp(r'^[0-9]{5}$').hasMatch('${profile['personnel_code']}') ||
        token is! String || token.isEmpty) {
      throw MarketerApiException('صدور کد پرسنلی تأیید نشد. با پشتیبانی تماس بگیرید.');
    }
    await saveToken(token);
    return map;
  }

  // ---------------------------------------------------------------------------
  // پنل‌ها
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> profile() async =>
      Map<String, dynamic>.from(await _get('/api/v1/marketers/me/') as Map);

  static Future<Map<String, dynamic>> performance() async =>
      Map<String, dynamic>.from(
          await _get('/api/v1/marketers/performance/') as Map);

  static Future<Map<String, dynamic>> finance() async =>
      Map<String, dynamic>.from(await _get('/api/v1/marketers/finance/') as Map);

  static Future<Map<String, dynamic>> updateFinance({
    String? bankAccount,
    String? cardNumber,
  }) async {
    final payload = <String, dynamic>{};
    if (bankAccount != null) payload['bank_account'] = bankAccount;
    if (cardNumber != null) payload['card_number'] = cardNumber;
    return Map<String, dynamic>.from(
      await _patch('/api/v1/marketers/finance/', payload) as Map,
    );
  }

  static Future<Map<String, dynamic>> contract() async =>
      Map<String, dynamic>.from(
          await _get('/api/v1/marketers/contract/', withToken: false) as Map);

  static Future<List<dynamic>> documents() async =>
      List<dynamic>.from(await _get('/api/v1/marketers/documents/') as List);

  static Future<Map<String, dynamic>> uploadDocument({
    required String title,
    required String filePath,
    required String fileName,
  }) async {
    final request =
        http.MultipartRequest('POST', _uri('/api/v1/marketers/documents/'));
    final headers = await _headers();
    headers.remove('Content-Type');
    request.headers.addAll(headers);
    request.fields['title'] = title;
    request.files
        .add(await http.MultipartFile.fromPath('file', filePath, filename: fileName));

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    return Map<String, dynamic>.from(_decode(response) as Map);
  }
}
