// کلاینت واحد API — هم به‌صورت استاتیک (ApiClient.get) و هم نمونه‌ای
// (final api = ApiClient(); api.get(...)) قابل استفاده است.
//
// آدرس سرور از --dart-define=HATEF_API_BASE خوانده می‌شود و در زمان اجرا
// با setServerUrl تغییر می‌کند و روی دستگاه ذخیره می‌ماند.

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// خطای HTTP سرور (کد وضعیت + پیام قابل نمایش).
class ApiException implements Exception {
  ApiException(this.statusCode, this.body, {String? message})
      : message = message ?? _defaultMessage(statusCode, body);

  final int statusCode;
  final dynamic body;
  final String message;

  static String _defaultMessage(int statusCode, dynamic body) {
    if (body is Map) {
      final detail = body['detail'] ?? body['error'] ?? body['message'];
      if (detail != null && detail.toString().trim().isNotEmpty) {
        return detail.toString();
      }
      for (final key in body.keys) {
        final value = body[key];
        if (value == null) continue;
        if (value is List && value.isNotEmpty) return value.first.toString();
        if (value.toString().trim().isNotEmpty) return value.toString();
      }
    }
    if (body is String && body.trim().isNotEmpty) return body.trim();
    return 'خطای سرور (کد $statusCode)';
  }

  @override
  String toString() => message;
}

/// خطای شبکه (نبود اینترنت، تایم‌اوت، DNS).
class ApiNetworkException implements Exception {
  ApiNetworkException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// نقشهٔ پاسخ که کد وضعیت را هم با خود دارد (سازگار با کدهای قدیمی).
class ApiMap extends MapBase<String, dynamic> {
  ApiMap(this._inner, {this.statusCode});

  final Map<String, dynamic> _inner;
  final int? statusCode;

  @override
  dynamic operator [](Object? key) => _inner[key];

  @override
  void operator []=(String key, dynamic value) => _inner[key] = value;

  @override
  void clear() => _inner.clear();

  @override
  Iterable<String> get keys => _inner.keys;

  @override
  dynamic remove(Object? key) => _inner.remove(key);
}

/// اعلان تغییر مدرسه/مستأجر برای ویجت‌هایی که گوش می‌دهند.
class TenantNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// نتیجهٔ شمارش خبرهای فوری خوانده‌نشده.
class UrgentUnreadResult {
  const UrgentUnreadResult({required this.count, this.items = const []});
  final int count;
  final List<dynamic> items;
}

/// کلاینت API. تمام متدها استاتیک هستند تا فراخوانی‌های قدیمی
/// (`ApiClient.get(...)`) بدون تغییر کار کنند؛ `ApiClient()` یک نمونه
/// برمی‌گرداند که همان متدها را به‌صورت نمونه‌ای ارائه می‌دهد.
class ApiClient {
  ApiClient._();

  /// سازندهٔ عمومی: `ApiClient()` → نمونهٔ کامل.
  factory ApiClient({String? baseUrl, String? tenantId}) {
    if (baseUrl != null && baseUrl.trim().isNotEmpty) ApiClient.baseUrl = normalizeServerUrl(baseUrl);
    if (tenantId != null) ApiClient.tenantId = tenantId;
    return ApiClientInstance();
  }

  static final ApiClientInstance instance = ApiClientInstance();

  // ---------------------------------------------------------------------------
  // پیکربندی سرور
  // ---------------------------------------------------------------------------

  static const String defaultBaseUrl = String.fromEnvironment(
    'HATEF_API_BASE',
    defaultValue: 'https://api.hatefap.ir',
  );

  static String baseUrl = defaultBaseUrl;

  static const String _serverUrlKey = 'server_base_url';

  /// «10.51.103.222» → «http://10.51.103.222:8000»
  static String normalizeServerUrl(String input) {
    var value = input.trim();
    if (value.isEmpty) return defaultBaseUrl;
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'http://$value';
    }
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return defaultBaseUrl;
    if (!uri.hasPort && uri.scheme == 'http') {
      value = '$value:8000';
    }
    return value;
  }

  static Future<String> setServerUrl(String input) async {
    final normalized = normalizeServerUrl(input);
    baseUrl = normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_serverUrlKey, normalized);
    } catch (_) {}
    return normalized;
  }

  static Future<String> resetServerUrl() async {
    baseUrl = defaultBaseUrl;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_serverUrlKey);
    } catch (_) {}
    return baseUrl;
  }

  static Future<bool> pingServer() async {
    try {
      final response = await http
          .get(_uri('/healthz'), headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 6));
      return response.statusCode >= 200 && response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // وضعیت نشست
  // ---------------------------------------------------------------------------

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const List<String> _tokenKeys = <String>['auth_token', 'access_token'];

  static String? token;
  static String? tenantId;
  static final TenantNotifier tenantChanges = TenantNotifier();

  static const Duration _timeout = Duration(seconds: 20);

  static http.Client? _testClient;
  static void setHttpClientForTesting(http.Client? client) => _testClient = client;

  static Map<String, String> headers({bool auth = true}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final tenant = tenantId;
    if (tenant != null && tenant.isNotEmpty) h['X-Tenant-ID'] = tenant;
    final t = token;
    if (auth && t != null && t.isNotEmpty) h['Authorization'] = 'Bearer $t';
    return h;
  }

  static Future<String?> _readStoredToken() async {
    for (final key in _tokenKeys) {
      try {
        final value = await _storage.read(key: key);
        if (value != null && value.isNotEmpty) return value;
      } catch (_) {}
    }
    return null;
  }

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_serverUrlKey);
      if (saved != null && saved.trim().isNotEmpty) {
        baseUrl = normalizeServerUrl(saved);
      }
    } catch (_) {}
    try {
      token = await _readStoredToken();
      tenantId = await _storage.read(key: 'tenant_id');
    } catch (_) {}
    tenantId ??= 'hatef';
  }

  static Future<String?> getToken() async {
    final t = token;
    if (t == null || t.isEmpty) {
      try {
        token = await _readStoredToken();
      } catch (_) {}
    }
    return token;
  }

  static Future<void> setToken(String? value) async {
    token = value;
    try {
      for (final key in _tokenKeys) {
        if (value == null || value.isEmpty) {
          await _storage.delete(key: key);
        } else {
          await _storage.write(key: key, value: value);
        }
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

  /// پاک‌سازی کامل نشست (خروج از حساب).
  static Future<void> clearSession() async {
    await setToken(null);
    await setTenantId(null);
  }

  // ---------------------------------------------------------------------------
  // لایهٔ انتقال
  // ---------------------------------------------------------------------------

  static Uri _uri(String endpoint, [Map<String, dynamic>? query]) {
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    final merged = <String, dynamic>{...uri.queryParameters, ...query};
    return uri.replace(
      queryParameters: merged.map((k, v) => MapEntry(k, '$v')),
    );
  }

  static dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (text.trim().isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      return text;
    }
  }

  static dynamic _wrap(http.Response response) {
    final body = _decode(response);
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (!ok) {
      final error = ApiException(response.statusCode, body);
      final data = body is Map
          ? <String, dynamic>{
              ...Map<String, dynamic>.from(body),
              'error': error.message,
              'status': response.statusCode,
            }
          : <String, dynamic>{
              'error': error.message,
              'status': response.statusCode,
            };
      return ApiMap(data, statusCode: response.statusCode);
    }
    if (body is Map) {
      return ApiMap(Map<String, dynamic>.from(body),
          statusCode: response.statusCode);
    }
    return body;
  }

  static Future<dynamic> _send(
      Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(_timeout);
    } catch (e) {
      throw ApiNetworkException('ارتباط با سرور برقرار نشد: $e');
    }
    return _wrap(response);
  }

  static Future<dynamic> get(
    String endpoint, {
    bool auth = true,
    Map<String, dynamic>? query,
  }) {
    final h = headers(auth: auth);
    final uri = _uri(endpoint, query);
    return _send(() => _testClient != null
        ? _testClient!.get(uri, headers: h)
        : http.get(uri, headers: h));
  }

  static Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> data, {
    bool auth = true,
    Map<String, dynamic>? query,
  }) {
    final h = headers(auth: auth);
    final uri = _uri(endpoint, query);
    final body = jsonEncode(data);
    return _send(() => _testClient != null
        ? _testClient!.post(uri, headers: h, body: body)
        : http.post(uri, headers: h, body: body));
  }

  static Future<dynamic> postEmpty(
    String endpoint, {
    bool auth = true,
    Map<String, dynamic>? query,
  }) =>
      post(endpoint, const <String, dynamic>{}, auth: auth, query: query);

  static Future<dynamic> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) =>
      _sendBody('PUT', endpoint, body, auth: auth);

  static Future<dynamic> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) =>
      _sendBody('PATCH', endpoint, body, auth: auth);

  static Future<dynamic> _sendBody(
    String method,
    String endpoint,
    Map<String, dynamic>? data, {
    bool auth = true,
  }) {
    final h = headers(auth: auth);
    final uri = _uri(endpoint);
    final encoded = jsonEncode(data ?? const <String, dynamic>{});
    return _send(() {
      final client = _testClient;
      if (client != null) {
        final request = http.Request(method, uri)
          ..headers.addAll(h)
          ..body = encoded;
        return client.send(request).then(http.Response.fromStream);
      }
      switch (method) {
        case 'PUT':
          return http.put(uri, headers: h, body: encoded);
        case 'PATCH':
          return http.patch(uri, headers: h, body: encoded);
        default:
          return http.post(uri, headers: h, body: encoded);
      }
    });
  }

  static Future<dynamic> delete(
    String endpoint, {
    Map<String, dynamic>? data,
    bool auth = true,
  }) {
    final h = headers(auth: auth);
    final uri = _uri(endpoint);
    final encoded = data == null ? null : jsonEncode(data);
    return _send(() => _testClient != null
        ? _testClient!.delete(uri, headers: h, body: encoded)
        : http.delete(uri, headers: h, body: encoded));
  }

  /// آپلود چندبخشی؛ هر دو شکل فراخوانی پشتیبانی می‌شود:
  /// `uploadMultipart(path, fields: {...}, file: File(...), fileFieldKey: 'logo')`
  /// `uploadMultipart(path, fields: {...}, bytes: data, filename: 'a.pdf')`
  static Future<dynamic> uploadMultipart(
    String endpoint, {
    Map<String, dynamic> fields = const <String, dynamic>{},
    Map<String, dynamic>? files,
    String fileFieldKey = 'file',
    String? field,
    dynamic file,
    Uint8List? bytes,
    List<int>? byteList,
    String? filename,
    String? filePath,
    bool auth = true,
  }) async {
    final request = http.MultipartRequest('POST', _uri(endpoint));
    final h = headers(auth: auth)..remove('Content-Type');
    request.headers.addAll(h);

    fields.forEach((k, v) {
      if (v == null) return;
      if (v is List) {
        for (final item in v) {
          request.fields['$k[]'] = item.toString();
        }
      } else {
        request.fields[k] = v.toString();
      }
    });

    final key = field ?? fileFieldKey;

    if (bytes != null) {
      request.files.add(
          http.MultipartFile.fromBytes(key, bytes, filename: filename ?? key));
    } else if (byteList != null) {
      request.files.add(http.MultipartFile.fromBytes(key, byteList,
          filename: filename ?? key));
    } else if (filePath != null && filePath.isNotEmpty) {
      request.files.add(await http.MultipartFile.fromPath(key, filePath));
    } else if (file != null) {
      final path = _filePathOf(file);
      if (path != null && path.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(key, path));
      }
    }

    if (files != null) {
      for (final entry in files.entries) {
        final value = entry.value;
        if (value == null) continue;
        if (value is String) {
          if (value.isEmpty) continue;
          request.files.add(await http.MultipartFile.fromPath(entry.key, value));
        } else if (value is Uint8List) {
          request.files.add(http.MultipartFile.fromBytes(entry.key, value,
              filename: entry.key));
        } else if (value is List<int>) {
          request.files.add(http.MultipartFile.fromBytes(entry.key, value,
              filename: entry.key));
        } else if (value is List) {
          for (final item in value) {
            if (item is String && item.isNotEmpty) {
              request.files
                  .add(await http.MultipartFile.fromPath(entry.key, item));
            }
          }
        } else {
          final path = _filePathOf(value);
          if (path != null && path.isNotEmpty) {
            request.files
                .add(await http.MultipartFile.fromPath(entry.key, path));
          }
        }
      }
    }

    http.Response response;
    try {
      final client = _testClient;
      if (client != null) {
        final streamed = await client.send(request).timeout(_timeout);
        response = await http.Response.fromStream(streamed);
      } else {
        final streamed = await request.send().timeout(_timeout);
        response = await http.Response.fromStream(streamed);
      }
    } catch (e) {
      throw ApiNetworkException('ارتباط با سرور برقرار نشد: $e');
    }
    return _wrap(response);
  }

  /// مسیر فایل از یک شیء File بدون import کردن dart:io در امضای عمومی.
  static String? _filePathOf(dynamic file) {
    try {
      final dynamic path = (file as dynamic).path;
      return path is String ? path : null;
    } catch (_) {
      return null;
    }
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
    final uri = _uri(endpoint);
    final m = method.toUpperCase();
    return _send(() {
      final client = _testClient;
      if (client != null) {
        final request = http.Request(m, uri)..headers.addAll(h);
        if (body != null) request.body = body;
        return client.send(request).then(http.Response.fromStream);
      }
      switch (m) {
        case 'PUT':
          return http.put(uri, headers: h, body: body);
        case 'PATCH':
          return http.patch(uri, headers: h, body: body);
        case 'DELETE':
          return http.delete(uri, headers: h, body: body);
        case 'GET':
          return http.get(uri, headers: h);
        default:
          return http.post(uri, headers: h, body: body);
      }
    });
  }

  // ---------------------------------------------------------------------------
  // احراز هویت با کد یک‌بارمصرف
  // ---------------------------------------------------------------------------

  static Future<dynamic> requestOtp(String phone) {
    return post(
      '/api/v1/auth/otp/request/',
      {'phone': phone, 'mobile': phone},
      auth: false,
    );
  }

  static Future<dynamic> verifyOtp(String phone, String code) async {
    final result = await post(
      '/api/v1/auth/otp/verify/',
      {'phone': phone, 'mobile': phone, 'code': code, 'otp': code},
      auth: false,
    );
    final raw = result is Map
        ? (result['access'] ?? result['token'] ?? result['access_token'])
        : null;
    if (raw is String && raw.isNotEmpty) {
      await setToken(raw);
    }
    return result;
  }

  static Future<dynamic> switchTenant(dynamic id) async {
    final result = await post(
      '/api/v1/auth/switch-tenant/',
      {'school_id': id, 'school_slug': id},
    );
    final raw = result is Map
        ? (result['access'] ?? result['token'] ?? result['access_token'])
        : null;
    if (raw is String && raw.isNotEmpty) {
      await setToken(raw);
    }
    await setTenantId(id?.toString());
    return result;
  }

  static Future<List<dynamic>> authorizedSchools() async {
    final result = await get('/api/v1/auth/schools/');
    if (result is Map && result['schools'] is List) {
      return result['schools'] as List;
    }
    if (result is List) return result;
    if (result is Map && result['results'] is List) {
      return result['results'] as List;
    }
    return <dynamic>[];
  }

  // ---------------------------------------------------------------------------
  // حالت نمایشی و پوستهٔ مدرسه
  // ---------------------------------------------------------------------------

  static Future<dynamic> demoSession() async {
    final result = await post('/api/v1/demo/session/', const {}, auth: false);
    final raw = result is Map
        ? (result['access'] ?? result['token'] ?? result['access_token'])
        : null;
    if (raw is String && raw.isNotEmpty) {
      await setToken(raw);
      await setTenantId('demo');
    }
    return result;
  }

  static Future<dynamic> schoolSkin(String schoolCode) {
    return get('/schools/$schoolCode/', auth: false);
  }

  // ---------------------------------------------------------------------------
  // خبر فوری
  // ---------------------------------------------------------------------------

  static Future<Map<String, dynamic>?> getActiveUrgentNews() async {
    final result = await get('/api/v1/announcements/active-urgent/');
    if (result is Map<String, dynamic>) return result;
    if (result is Map) return Map<String, dynamic>.from(result);
    if (result is List && result.isNotEmpty) {
      final first = result.first;
      if (first is Map) return Map<String, dynamic>.from(first);
    }
    return null;
  }

  static Future<UrgentUnreadResult> getUnreadUrgentNews() async {
    final result = await get('/api/v1/announcements/unread-urgent-count/');
    if (result is Map) {
      final raw = result['count'] ?? result['unread_count'] ?? result['results'];
      if (raw is int) return UrgentUnreadResult(count: raw);
      if (raw is List) return UrgentUnreadResult(count: raw.length);
      return const UrgentUnreadResult(count: 0);
    }
    if (result is List) return UrgentUnreadResult(count: result.length);
    return const UrgentUnreadResult(count: 0);
  }

  static Future<dynamic> markUrgentNewsAsRead({List<dynamic>? ids}) {
    return post(
      '/api/v1/announcements/mark-urgent-read/',
      <String, dynamic>{if (ids != null && ids.isNotEmpty) 'ids': ids},
    );
  }

  static Future<dynamic> markUrgentNewsSeen({List<dynamic>? ids}) =>
      markUrgentNewsAsRead(ids: ids);

  // ---------------------------------------------------------------------------
  // ثبت اشتراک / آگهی
  // ---------------------------------------------------------------------------

  static Future<bool> submitSubscriptionRequest({
    Map<String, dynamic>? payload,
    String? applicantType,
    String? applicantName,
    String? nationalId,
    String? nationalCode,
    String? mobile,
    String? phone,
    String? schoolName,
    String? schoolCode,
    String? kind,
    String? description,
    String? details,
    String? province,
    String? city,
    String? planId,
    String? paymentRef,
    String? referralCode,
    String? educationLevel,
    Object? logo,
  }) async {
    final data = <String, dynamic>{};
    if (payload != null) data.addAll(payload);

    void putIf(String key, String? value) {
      if (value != null && value.trim().isNotEmpty && !data.containsKey(key)) {
        data[key] = value.trim();
      }
    }

    putIf('applicant_type', applicantType);
    putIf('applicant_name', applicantName);
    putIf('national_id', nationalId);
    putIf('national_code', nationalCode ?? nationalId);
    putIf('mobile', mobile ?? phone);
    putIf('phone', phone ?? mobile);
    putIf('school_name', schoolName);
    putIf('school_code', schoolCode);
    putIf('kind', kind);
    putIf('description', description ?? details);
    putIf('details', details);
    putIf('province', province);
    putIf('city', city);
    putIf('plan_id', planId);
    putIf('payment_ref', paymentRef);
    putIf('referral_code', referralCode);
    putIf('education_level', educationLevel);
    if (logo != null) data['logo'] = logo;

    var result = await post(
      '/api/v1/subscription-requests/',
      data,
      auth: false,
    );
    if (result is Map && result.containsKey('error')) {
      result = await post(
        '/api/tenants/register-subscription/',
        data,
        auth: false,
      );
    }
    if (result is! Map) return false;
    if (result.containsKey('error')) return false;
    return true;
  }
}

/// نمونهٔ کلاینت: همان API استاتیک را به شکل نمونه‌ای ارائه می‌دهد تا
/// `final api = ApiClient(); await api.get(...)` هم کار کند.
class ApiClientInstance extends ApiClient {
  ApiClientInstance() : super._();

  String get baseUrl => ApiClient.baseUrl;
  set baseUrl(String value) => ApiClient.baseUrl = value;

  String? get token => ApiClient.token;
  set token(String? value) => ApiClient.token = value;

  String? get tenantId => ApiClient.tenantId;
  set tenantId(String? value) => ApiClient.tenantId = value;

  TenantNotifier get tenantChanges => ApiClient.tenantChanges;

  Map<String, String> headers({bool auth = true}) =>
      ApiClient.headers(auth: auth);

  Future<void> init() => ApiClient.init();
  Future<String?> getToken() => ApiClient.getToken();
  Future<void> setToken(String? value) => ApiClient.setToken(value);
  Future<void> clearToken() => ApiClient.clearToken();
  Future<void> setTenantId(String? value) => ApiClient.setTenantId(value);
  Future<void> clearSession() => ApiClient.clearSession();

  String normalizeServerUrl(String input) => ApiClient.normalizeServerUrl(input);
  Future<String> setServerUrl(String input) => ApiClient.setServerUrl(input);
  Future<String> resetServerUrl() => ApiClient.resetServerUrl();
  Future<bool> pingServer() => ApiClient.pingServer();

  Future<dynamic> get(String endpoint,
          {bool auth = true, Map<String, dynamic>? query}) =>
      ApiClient.get(endpoint, auth: auth, query: query);

  Future<dynamic> post(String endpoint, Map<String, dynamic> data,
          {bool auth = true, Map<String, dynamic>? query}) =>
      ApiClient.post(endpoint, data, auth: auth, query: query);

  Future<dynamic> postEmpty(String endpoint,
          {bool auth = true, Map<String, dynamic>? query}) =>
      ApiClient.postEmpty(endpoint, auth: auth, query: query);

  Future<dynamic> put(String endpoint,
          {Map<String, dynamic>? body, bool auth = true}) =>
      ApiClient.put(endpoint, body: body, auth: auth);

  Future<dynamic> patch(String endpoint,
          {Map<String, dynamic>? body, bool auth = true}) =>
      ApiClient.patch(endpoint, body: body, auth: auth);

  Future<dynamic> delete(String endpoint,
          {Map<String, dynamic>? data, bool auth = true}) =>
      ApiClient.delete(endpoint, data: data, auth: auth);

  Future<dynamic> uploadMultipart(
    String endpoint, {
    Map<String, dynamic> fields = const <String, dynamic>{},
    Map<String, dynamic>? files,
    String fileFieldKey = 'file',
    String? field,
    dynamic file,
    Uint8List? bytes,
    List<int>? byteList,
    String? filename,
    String? filePath,
    bool auth = true,
  }) =>
      ApiClient.uploadMultipart(
        endpoint,
        fields: fields,
        files: files,
        fileFieldKey: fileFieldKey,
        field: field,
        file: file,
        bytes: bytes,
        byteList: byteList,
        filename: filename,
        filePath: filePath,
        auth: auth,
      );

  Future<dynamic> requestWithIdempotency({
    required String endpoint,
    required String method,
    dynamic data,
    String? idempotencyKey,
  }) =>
      ApiClient.requestWithIdempotency(
        endpoint: endpoint,
        method: method,
        data: data,
        idempotencyKey: idempotencyKey,
      );

  Future<dynamic> requestOtp(String phone) => ApiClient.requestOtp(phone);
  Future<dynamic> verifyOtp(String phone, String code) =>
      ApiClient.verifyOtp(phone, code);
  Future<dynamic> switchTenant(dynamic id) => ApiClient.switchTenant(id);
  Future<List<dynamic>> authorizedSchools() => ApiClient.authorizedSchools();
  Future<dynamic> demoSession() => ApiClient.demoSession();
  Future<dynamic> schoolSkin(String schoolCode) =>
      ApiClient.schoolSkin(schoolCode);

  Future<Map<String, dynamic>?> getActiveUrgentNews() =>
      ApiClient.getActiveUrgentNews();
  Future<UrgentUnreadResult> getUnreadUrgentNews() =>
      ApiClient.getUnreadUrgentNews();
  Future<dynamic> markUrgentNewsAsRead({List<dynamic>? ids}) =>
      ApiClient.markUrgentNewsAsRead(ids: ids);
  Future<dynamic> markUrgentNewsSeen({List<dynamic>? ids}) =>
      ApiClient.markUrgentNewsSeen(ids: ids);

  Future<bool> submitSubscriptionRequest({
    Map<String, dynamic>? payload,
    String? applicantType,
    String? applicantName,
    String? nationalId,
    String? nationalCode,
    String? mobile,
    String? phone,
    String? schoolName,
    String? schoolCode,
    String? kind,
    String? description,
    String? details,
    String? province,
    String? city,
    String? planId,
    String? paymentRef,
    String? referralCode,
  }) =>
      ApiClient.submitSubscriptionRequest(
        payload: payload,
        applicantType: applicantType,
        applicantName: applicantName,
        nationalId: nationalId,
        nationalCode: nationalCode,
        mobile: mobile,
        phone: phone,
        schoolName: schoolName,
        schoolCode: schoolCode,
        kind: kind,
        description: description,
        details: details,
        province: province,
        city: city,
        planId: planId,
        paymentRef: paymentRef,
        referralCode: referralCode,
      );
}
