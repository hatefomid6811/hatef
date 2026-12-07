import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// خطای لایهٔ شبکه/سرور.
///
/// همهٔ متدهای [ApiClient] در صورت خطا یک [ApiException] پرتاب می‌کنند تا
/// نقاط فراخوانی بتوانند با `error.statusCode` تصمیم بگیرند.
class ApiException implements Exception {
  ApiException(this.statusCode, this.body, {String? message})
      : message = message ?? _defaultMessage(statusCode, body);

  final int statusCode;
  final dynamic body;
  final String message;

  static String _defaultMessage(int statusCode, dynamic body) {
    if (body is Map) {
      for (final key in const ['detail', 'message', 'error', 'non_field_errors']) {
        final value = body[key];
        if (value is String && value.trim().isNotEmpty) return value;
        if (value is List && value.isNotEmpty) return value.first.toString();
      }
    }
    if (body is String && body.trim().isNotEmpty) return body;
    switch (statusCode) {
      case 400:
        return 'اطلاعات ارسالی معتبر نیست.';
      case 401:
        return 'نشست معتبر نیست؛ دوباره وارد شوید.';
      case 403:
        return 'دسترسی به این بخش ممکن نیست.';
      case 404:
        return 'موردی یافت نشد.';
      case 409:
        return 'انجام این عملیات در حال حاضر ممکن نیست.';
      case 429:
        return 'تعداد درخواست‌ها زیاد است؛ کمی بعد دوباره تلاش کنید.';
      default:
        return statusCode >= 500
            ? 'سرور در دسترس نیست؛ دوباره تلاش کنید.'
            : 'دریافت پاسخ سرور موفق نبود.';
    }
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// خطای اتصال (بدون پاسخ سرور).
class ApiNetworkException implements Exception {
  ApiNetworkException(this.cause);
  final Object cause;
  @override
  String toString() => 'ارتباط با سرور برقرار نشد: $cause';
}

/// نقشهٔ پاسخ سرور که علاوه بر داده‌ها، `statusCode` را هم دارد.
///
/// این کار باعث می‌شود هم `response['field']` و هم `response.statusCode`
/// روی نتیجهٔ متدهای [ApiClient] کار کند و هیچ نقطهٔ فراخوانی نشکند.
class ApiMap extends MapBase<String, dynamic> {
  ApiMap(this._data, {this.statusCode = 200});

  final Map<String, dynamic> _data;
  final int statusCode;

  @override
  dynamic operator [](Object? key) => _data[key];

  @override
  void operator []=(String key, dynamic value) => _data[key] = value;

  @override
  void clear() => _data.clear();

  @override
  Iterable<String> get keys => _data.keys;

  @override
  dynamic remove(Object? key) => _data.remove(key);

  /// دسترسی به نقشهٔ خام (برای `Map<String, dynamic>.from(...)`).
  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_data);
}

class TenantNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

class ApiClient {
  static final ApiClient instance = ApiClient._();

  /// سازندهٔ عمومی برای تست‌ها؛ در اپ از [instance] استفاده کنید.
  ApiClient({String? baseUrl, String? tenantId}) {
    if (baseUrl != null && baseUrl.isNotEmpty) this.baseUrl = baseUrl;
    if (tenantId != null && tenantId.isNotEmpty) this.tenantId = tenantId;
  }

  ApiClient._();

  /// آدرس پیش‌فرض سرور (قابل تغییر از داخل برنامه و ذخیره‌شده روی دستگاه).
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.223.67.222:8000',
  );

  /// آدرس فعال سرور. با [setServerUrl] تغییر می‌کند و روی دستگاه می‌ماند.
  String baseUrl = defaultBaseUrl;

  static const String _serverUrlKey = 'server_base_url';

  /// نرمال‌سازی آدرس واردشده توسط کاربر.
  ///
  /// «10.51.103.222» → «http://10.51.103.222:8000»
  /// «http://1.2.3.4» → «http://1.2.3.4:8000»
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
    if (!uri.hasPort) {
      value = '$value:8000';
    }
    return value;
  }

  /// ذخیرهٔ آدرس سرور روی دستگاه و اعمال فوری آن.
  Future<String> setServerUrl(String input) async {
    final normalized = normalizeServerUrl(input);
    baseUrl = normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_serverUrlKey, normalized);
    } catch (_) {}
    return normalized;
  }

  /// بازگرداندن آدرس سرور به مقدار پیش‌فرض.
  Future<String> resetServerUrl() async {
    baseUrl = defaultBaseUrl;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_serverUrlKey);
    } catch (_) {}
    return baseUrl;
  }

  /// بررسی سریع در دسترس بودن سرور (بدون پرتاب خطا).
  Future<bool> pingServer() async {
    try {
      final response = await http
          .get(_uri('/healthz'), headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 6));
      return response.statusCode >= 200 && response.statusCode < 400;
    } catch (_) {
      return false;
    }
  }

  final FlutterSecureStorage _storage = FlutterSecureStorage();

  String? token;
  String? tenantId;

  final TenantNotifier tenantChanges = TenantNotifier();

  final Duration _timeout = const Duration(seconds: 15);

  /// کلاینت جایگزین برای تست‌ها (اختیاری).
  static http.Client? _testClient;
  static void setHttpClientForTesting(http.Client? client) => _testClient = client;

  Map<String, String> headers({bool auth = true, bool tenant = true}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (tenant && tenantId != null && tenantId!.isNotEmpty) {
      h['X-Tenant-ID'] = tenantId!;
    }
    if (auth && token != null && token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  /// کلیدهای ذخیره‌سازی توکن.
  ///
  /// صفحهٔ ورود توکن را زیر `access_token` می‌نویسد و بعضی سرویس‌ها
  /// `auth_token` را می‌خوانند؛ هر دو کلید هم‌زمان نگه داشته می‌شوند.
  static const List<String> _tokenKeys = <String>['auth_token', 'access_token'];

  Future<String?> _readStoredToken() async {
    for (final key in _tokenKeys) {
      try {
        final value = await _storage.read(key: key);
        if (value != null && value.isNotEmpty) return value;
      } catch (_) {}
    }
    return null;
  }

  Future<void> init() async {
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

  Future<String?> getToken() async {
    if (token == null || token!.isEmpty) {
      try {
        token = await _readStoredToken();
      } catch (_) {}
    }
    return token;
  }

  Future<void> setToken(String? value) async {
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

  Future<void> clearToken() => setToken(null);

  Future<void> setTenantId(String? value) async {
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

  Uri _uri(String endpoint, [Map<String, dynamic>? query]) {
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    final merged = <String, dynamic>{...uri.queryParameters, ...query};
    return uri.replace(
      queryParameters: merged.map((k, v) => MapEntry(k, '$v')),
    );
  }

  dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (text.trim().isEmpty) return null;
    try {
      return jsonDecode(text);
    } catch (_) {
      return text;
    }
  }

  /// ارسال درخواست و برگرداندن بدنهٔ JSON.
  ///
  /// در صورت خطای HTTP یا شبکه، یک Map با کلید `error` برمی‌گردد تا
  /// نقاط فراخوانی (مثل موتور همگام‌سازی) بتوانند بدون try/catch تصمیم بگیرند.
  Future<dynamic> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(_timeout);
    } catch (e) {
      return <String, dynamic>{'error': 'ارتباط با سرور برقرار نشد: $e'};
    }
    final body = _decode(response);
    if (response.statusCode >= 400) {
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
      return ApiMap(
        Map<String, dynamic>.from(body),
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  Future<dynamic> get(
    String endpoint, {
    bool auth = true,
    bool tenant = true,
    Map<String, dynamic>? query,
  }) {
    final h = headers(auth: auth, tenant: tenant);
    final uri = _uri(endpoint, query);
    return _send(() => _testClient != null
        ? _testClient!.get(uri, headers: h)
        : http.get(uri, headers: h));
  }

  Future<dynamic> post(
    String endpoint,
    Map<String, dynamic> data, {
    bool auth = true,
    bool tenant = true,
    Map<String, dynamic>? query,
  }) {
    final h = headers(auth: auth, tenant: tenant);
    final uri = _uri(endpoint, query);
    final body = jsonEncode(data);
    return _send(() => _testClient != null
        ? _testClient!.post(uri, headers: h, body: body)
        : http.post(uri, headers: h, body: body));
  }

  /// نسخهٔ بدون بدنه برای درخواست‌های POST خالی.
  Future<dynamic> postEmpty(
    String endpoint, {
    bool auth = true,
    bool tenant = true,
    Map<String, dynamic>? query,
  }) => post(
        endpoint,
        const <String, dynamic>{},
        auth: auth,
        tenant: tenant,
        query: query,
      );

  /// `put(path, body: {...})` — تنها شکل فراخوانی در اپ.
  Future<dynamic> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) {
    return _sendBody('PUT', endpoint, body, auth: auth);
  }

  Future<dynamic> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) {
    return _sendBody('PATCH', endpoint, body, auth: auth);
  }

  Future<dynamic> _sendBody(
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

  Future<dynamic> delete(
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

  /// آپلود چندبخشی.
  ///
  /// دو شکل فراخوانی پشتیبانی می‌شود:
  /// - `uploadMultipart(path, fields: {...}, files: {'logo': '/path'})`
  /// - `uploadMultipart(path, field: 'file', bytes: data, filename: 'a.pdf')`
  Future<dynamic> uploadMultipart(
    String endpoint, {
    Map<String, dynamic> fields = const <String, dynamic>{},
    Map<String, dynamic>? files,
    String fileFieldKey = 'file',
    String? field,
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
      request.files.add(http.MultipartFile.fromBytes(
        key,
        bytes,
        filename: filename ?? key,
      ));
    } else if (byteList != null) {
      request.files.add(http.MultipartFile.fromBytes(
        key,
        byteList,
        filename: filename ?? key,
      ));
    } else if (filePath != null && filePath.isNotEmpty) {
      request.files.add(await http.MultipartFile.fromPath(key, filePath));
    }

    if (files != null) {
      for (final entry in files.entries) {
        final value = entry.value;
        if (value == null) continue;
        if (value is String) {
          if (value.isEmpty) continue;
          request.files.add(await http.MultipartFile.fromPath(entry.key, value));
        } else if (value is Uint8List) {
          request.files.add(http.MultipartFile.fromBytes(
            entry.key,
            value,
            filename: entry.key,
          ));
        } else if (value is List<int>) {
          request.files.add(http.MultipartFile.fromBytes(
            entry.key,
            value,
            filename: entry.key,
          ));
        } else if (value is List) {
          for (final item in value) {
            if (item is String && item.isNotEmpty) {
              request.files
                  .add(await http.MultipartFile.fromPath(entry.key, item));
            }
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
      return <String, dynamic>{'error': 'ارتباط با سرور برقرار نشد: $e'};
    }

    final body = _decode(response);
    if (response.statusCode >= 400) {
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
      return ApiMap(
        Map<String, dynamic>.from(body),
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  Future<dynamic> requestWithIdempotency({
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

  Future<dynamic> requestOtp(String phone) {
    return post(
      '/api/v1/auth/otp/request/',
      {'phone': phone, 'mobile': phone},
      auth: false,
    );
  }

  Future<dynamic> verifyOtp(String phone, String code) async {
    final result = await post(
      '/api/v1/auth/otp/verify/',
      {'phone': phone, 'mobile': phone, 'code': code},
      auth: false,
    );
    final raw = result is Map
        ? (result['token'] ?? result['access'] ?? result['access_token'])
        : null;
    if (raw is String && raw.isNotEmpty) {
      await setToken(raw);
    }
    return result;
  }

  Future<dynamic> switchTenant(dynamic id) async {
    final result = await post(
      '/api/v1/auth/switch-tenant/',
      {'school_id': id, 'school_slug': id},
    );
    final raw = result is Map
        ? (result['token'] ?? result['access'] ?? result['access_token'])
        : null;
    if (raw is String && raw.isNotEmpty) {
      await setToken(raw);
    }
    await setTenantId(id?.toString());
    return result;
  }

  Future<List<dynamic>> authorizedSchools() async {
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

  // ---------- حالت نمایشی (دمو) ----------

  /// ورود یک‌کلیکی به مدرسهٔ نمایشی؛ توکن برگشتی اسکوپ‌شده به همان مدرسه است.
  Future<dynamic> demoSession() async {
    // مسیر عمومی است: نباید هدر X-Tenant-ID بفرستد، وگرنه میان‌افزار
    // مستأجر «hatef» را می‌بیند، مدرسه‌ای با این شناسه پیدا نمی‌کند و ۴۰۳ می‌دهد.
    final result = await post(
      '/api/v1/demo/session/',
      const {},
      auth: false,
      tenant: false,
    );
    final raw = result is Map
        ? (result['access'] ?? result['token'] ?? result['access_token'])
        : null;
    if (raw is String && raw.isNotEmpty) {
      await setToken(raw);
      await setTenantId('demo');
    }
    return result;
  }

  /// پوستهٔ ظاهری مدرسه (رنگ/تم) — مسیر ریشه‌ای، بدون پیشوند api/v1.
  Future<dynamic> schoolSkin(String schoolCode) {
    return get('/schools/$schoolCode/', auth: false, tenant: false);
  }

  // ---------- خبر فوری ----------

  Future<Map<String, dynamic>?> getActiveUrgentNews() async {
    final result = await get('/api/v1/announcements/active-urgent/');
    if (result is Map<String, dynamic>) return result;
    if (result is Map) return Map<String, dynamic>.from(result);
    if (result is List && result.isNotEmpty) {
      final first = result.first;
      if (first is Map) return Map<String, dynamic>.from(first);
    }
    return null;
  }

  Future<UrgentUnreadResult> getUnreadUrgentNews() async {
    final result = await get('/api/v1/announcements/unread-urgent-count/');
    if (result is Map) {
      final raw = result['count'] ?? result['unread_count'] ?? result['results'];
      if (raw is int) return UrgentUnreadResult(count: raw);
      if (raw is List) return UrgentUnreadResult(count: raw.length);
      return UrgentUnreadResult(count: 0);
    }
    if (result is List) return UrgentUnreadResult(count: result.length);
    return UrgentUnreadResult(count: 0);
  }

  Future<dynamic> markUrgentNewsAsRead({List<dynamic>? ids}) {
    return post(
      '/api/v1/announcements/mark-urgent-read/',
      <String, dynamic>{if (ids != null && ids.isNotEmpty) 'ids': ids},
    );
  }

  Future<dynamic> markUrgentNewsSeen({List<dynamic>? ids}) =>
      markUrgentNewsAsRead(ids: ids);

  // ---------- ثبت اشتراک / آگهی ----------

  /// ثبت درخواست اشتراک یا آگهی.
  ///
  /// هم با `payload:` (نقشهٔ آماده) و هم با فیلدهای نام‌دار قابل فراخوانی است.
  Future<bool> submitSubscriptionRequest({
    Map<String, dynamic>? payload,
    String? applicantName,
    String? nationalId,
    String? mobile,
    String? phone,
    String? schoolName,
    String? schoolCode,
    String? kind,
    String? description,
    String? details,
    String? province,
    String? city,
    String? referralCode,
  }) async {
    final data = <String, dynamic>{};
    if (payload != null) data.addAll(payload);

    void putIf(String key, String? value) {
      if (value != null && value.trim().isNotEmpty && !data.containsKey(key)) {
        data[key] = value.trim();
      }
    }

    putIf('applicant_name', applicantName);
    putIf('national_id', nationalId);
    putIf('mobile', mobile ?? phone);
    putIf('phone', phone ?? mobile);
    putIf('school_name', schoolName);
    putIf('school_code', schoolCode);
    putIf('kind', kind);
    putIf('description', description ?? details);
    putIf('details', details);
    putIf('referral_code', referralCode);
    putIf('province', province);
    putIf('city', city);

    var result = await post(
      '/api/v1/subscription-requests/',
      data,
      auth: false,
    );
    if (result is Map && result.containsKey('error')) {
      // مسیر قدیمی بک‌اند به‌عنوان جایگزین.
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

/// نتیجهٔ شمارش خبرهای فوری خوانده‌نشده.
class UrgentUnreadResult {
  const UrgentUnreadResult({required this.count, this.items = const []});
  final int count;
  final List<dynamic> items;
}
