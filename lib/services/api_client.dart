import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// کلاینت واحد شبکهٔ هاتف.
///
/// همهٔ فراخوانی‌ها **استاتیک** هستند (`ApiClient.get(...)`)، چون در کل
/// پروژه به همین شکل صدا زده می‌شوند. برای سازگاری با کدهای قدیمی که
/// `ApiClient()` می‌ساختند، سازندهٔ بدون‌پارامتر هم مجاز است و متدهای
/// نمونهٔ معدود (`getToken`) به همان توابع استاتیک وصل می‌شوند.
class ApiClient {
  ApiClient();

  static const String baseUrl = 'https://api.hatefap.ir';
  static final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// توکن دسترسی جاری (پس از [init] پر می‌شود).
  static String? token;

  /// شناسهٔ مدرسه/مستأجر جاری.
  static String tenantId = 'hatef';

  /// نوتیفایر تغییر مستأجر برای ویجت‌هایی که گوش می‌دهند.
  static final ChangeNotifier tenantChanges = _TenantNotifier();

  // ---------------------------------------------------------------------------
  // نشست
  // ---------------------------------------------------------------------------

  static Future<void> init() async {
    token = await _storage.read(key: 'access_token') ??
        await _storage.read(key: 'auth_token');
    tenantId = await _storage.read(key: 'school_code') ??
        await _storage.read(key: 'tenant_id') ??
        'hatef';
    _ping();
  }

  static Future<void> setTenantId(String id) async {
    tenantId = id.trim();
    await _storage.write(key: 'tenant_id', value: tenantId);
    _ping();
  }

  static Future<String?> getToken() async {
    if (token != null && token!.isNotEmpty) return token;
    token = await _storage.read(key: 'access_token') ??
        await _storage.read(key: 'auth_token');
    return token;
  }

  static Future<void> clearSession() async {
    token = null;
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: 'refresh_token');
    _ping();
  }

  static void _ping() {
    final notifier = tenantChanges;
    if (notifier is _TenantNotifier) notifier.ping();
  }

  // ---------------------------------------------------------------------------
  // هدرها
  // ---------------------------------------------------------------------------

  static Future<Map<String, String>> headers({
    bool auth = true,
    String? idempotencyKey,
  }) async {
    final Map<String, String> h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-Tenant-ID': tenantId,
    };
    if (auth) {
      final String? t = await getToken();
      if (t != null && t.isNotEmpty) h['Authorization'] = 'Bearer $t';
    }
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      h['X-Idempotency-Key'] = idempotencyKey;
    }
    return h;
  }

  // ---------------------------------------------------------------------------
  // HTTP
  // ---------------------------------------------------------------------------

  static Future<dynamic> get(String endpoint, {bool auth = true}) async {
    final http.Response r = await http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: await headers(auth: auth),
    );
    return _decode(r);
  }

  static Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> data, {
    bool auth = true,
  }) async {
    final http.Response r = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: await headers(auth: auth),
      body: jsonEncode(data),
    );
    return _decode(r);
  }

  /// برمی‌گرداند `http.Response` خام (بعضی صفحه‌ها `statusCode` را می‌خوانند).
  static Future<http.Response> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    return http.put(
      Uri.parse('$baseUrl$endpoint'),
      headers: await headers(auth: auth),
      body: jsonEncode(body ?? <String, dynamic>{}),
    );
  }

  static Future<dynamic> requestWithIdempotency({
    required String endpoint,
    required String method,
    required Map<String, dynamic> data,
    required String idempotencyKey,
  }) async {
    final Map<String, String> h =
        await headers(idempotencyKey: idempotencyKey);
    final Uri url = Uri.parse('$baseUrl$endpoint');
    final http.Response r;
    switch (method.toUpperCase()) {
      case 'PUT':
        r = await http.put(url, headers: h, body: jsonEncode(data));
        break;
      case 'DELETE':
        r = await http.delete(url, headers: h, body: jsonEncode(data));
        break;
      case 'POST':
      default:
        r = await http.post(url, headers: h, body: jsonEncode(data));
        break;
    }
    return _decode(r);
  }

  /// آپلود چندبخشی (فایل + فیلدهای متنی).
  static Future<dynamic> uploadMultipart(
    String endpoint, {
    Map<String, String> fields = const <String, String>{},
    File? file,
    String fileFieldKey = 'file',
  }) async {
    final Uri uri = Uri.parse('$baseUrl$endpoint');
    final http.MultipartRequest req = http.MultipartRequest('POST', uri);
    final Map<String, String> h = await headers();
    h.remove('Content-Type'); // مرز multipart را خود http تعیین می‌کند
    req.headers.addAll(h);
    req.fields.addAll(fields);
    if (file != null && await file.exists()) {
      req.files
          .add(await http.MultipartFile.fromPath(fileFieldKey, file.path));
    }
    final http.StreamedResponse streamed = await req.send();
    final http.Response r = await http.Response.fromStream(streamed);
    return _decode(r);
  }

  static dynamic _decode(http.Response r) {
    if (r.statusCode >= 200 && r.statusCode < 300) {
      if (r.bodyBytes.isEmpty) return null;
      try {
        return jsonDecode(utf8.decode(r.bodyBytes));
      } catch (_) {
        return null;
      }
    }
    throw ApiException(r.statusCode, r.body);
  }

  // ---------------------------------------------------------------------------
  // احراز هویت
  // ---------------------------------------------------------------------------

  static Future<dynamic> requestOtp(String phone) =>
      post('/api/v1/auth/otp/request/', <String, dynamic>{'phone': phone},
          auth: false);

  static Future<dynamic> verifyOtp(String phone, String code) =>
      post('/api/v1/auth/otp/verify/',
          <String, dynamic>{'phone': phone, 'code': code},
          auth: false);

  static Future<List<Map<String, dynamic>>> authorizedSchools() async {
    final dynamic r = await get('/api/v1/auth/schools/');
    final dynamic raw = (r is Map && r['schools'] is List) ? r['schools'] : r;
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((Map e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return <Map<String, dynamic>>[];
  }

  /// تغییر مدرسهٔ فعال؛ توکن تازهٔ محدود به همان مدرسه ذخیره می‌شود.
  static Future<bool> switchTenant(String schoolCode) async {
    try {
      final dynamic r = await post('/api/v1/auth/switch-tenant/',
          <String, dynamic>{'school_code': schoolCode});
      if (r is Map && r['access'] is String) {
        token = r['access'] as String;
        await _storage.write(key: 'access_token', value: token);
        if (r['refresh'] is String) {
          await _storage.write(key: 'refresh_token', value: r['refresh']);
        }
        await _storage.write(key: 'school_code', value: schoolCode);
        tenantId = schoolCode;
        _ping();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// ثبت درخواست اشتراک/آگهی (فرم‌های قدیمی).
  static Future<bool> submitSubscriptionRequest({
    required String applicantName,
    required String nationalId,
    required String mobile,
    required String schoolName,
    required String kind,
  }) async {
    try {
      await post(
        '/api/v1/tenants/register-subscription/',
        <String, dynamic>{
          'applicant_name': applicantName,
          'national_id': nationalId,
          'mobile': mobile,
          'school_name': schoolName,
          'kind': kind,
        },
        auth: false,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // خبر فوری
  // ---------------------------------------------------------------------------

  static Future<Map<String, dynamic>> getUnreadUrgentNews() async {
    final dynamic r = await get('/api/v1/announcements/unread-urgent-count/');
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{'count': 0};
  }

  static Future<dynamic> getActiveUrgentNews() =>
      get('/api/v1/announcements/active-urgent/');

  static Future<void> markUrgentNewsAsRead() =>
      post('/api/v1/announcements/mark-urgent-read/', <String, dynamic>{});

  // ---------------------------------------------------------------------------
  // سازگاری با کدهای نمونه‌محور قدیمی
  // ---------------------------------------------------------------------------

  String get baseUrlInstance => baseUrl;
  Future<String?> getTokenInstance() => getToken();
}

/// خطای پاسخ سرور همراه با کد وضعیت HTTP.
class ApiException implements Exception {
  ApiException(this.statusCode, this.body);

  final int statusCode;
  final String body;

  @override
  String toString() => 'خطای شبکه: $statusCode - $body';
}

class _TenantNotifier extends ChangeNotifier {
  void ping() => notifyListeners();
}
