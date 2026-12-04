import 'dart:convert';
import 'dart:io' show File;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// خطای لایهٔ شبکه؛ بدنهٔ پاسخ سرور را هم نگه می‌دارد تا UI بتواند
/// پیام فارسی سرور را نمایش دهد.
class ApiException implements Exception {
  ApiException(this.statusCode, this.body);

  final int statusCode;
  final dynamic body;

  String get message {
    if (body is Map) {
      final m = body as Map;
      for (final key in ['detail', 'message', 'error', 'non_field_errors']) {
        final v = m[key];
        if (v is String && v.isNotEmpty) return v;
        if (v is List && v.isNotEmpty) return v.first.toString();
      }
      final firstKey = m.keys.isEmpty ? null : m.keys.first;
      if (firstKey != null) {
        final v = m[firstKey];
        if (v is String && v.isNotEmpty) return v;
        if (v is List && v.isNotEmpty) return v.first.toString();
      }
    }
    if (body is String && body.isNotEmpty) return body;
    return 'خطای سرور ($statusCode)';
  }

  @override
  String toString() => 'ApiException($statusCode): $body';
}

/// اعلان تغییر مستأجر (مدرسه) به ویجت‌هایی که به آن گوش می‌دهند.
class TenantNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// نتیجهٔ شمارش خبرهای فوری خوانده‌نشده.
class UrgentUnreadResult {
  const UrgentUnreadResult({required this.count, required this.ids});

  final int count;
  final List<dynamic> ids;
}

/// کلاینت API.
///
/// همهٔ متدها **استاتیک** هستند: `ApiClient.get(...)`، `ApiClient.post(...)`.
///
/// برای سازگاری با کدهای قدیمی که `ApiClient()` می‌ساختند و متدها را روی
/// نمونه صدا می‌زدند (`apiClient.get(...)`)، کلاس یک سازندهٔ عمومی دارد و
/// فراخوانی‌های نمونه‌ای از طریق [noSuchMethod] به همان متدهای استاتیک
/// هدایت می‌شوند. بنابراین هیچ‌جای پروژه لازم نیست تغییر کند.
class ApiClient {
  const ApiClient();

  /// نمونهٔ سراسری؛ کدهای قدیمی‌تر از `ApiClient.instance` استفاده می‌کنند.
  ///
  /// نوع آن عمداً `dynamic` است تا فراخوانی‌های نمونه‌ای
  /// (`ApiClient.instance.get(...)`) در زمان کامپایل به اعضای استاتیک
  /// گره نخورند و از طریق [noSuchMethod] به متدهای استاتیک هدایت شوند.
  static final dynamic instance = const ApiClient();

  /// آدرس سرور. با `--dart-define=API_BASE_URL=...` قابل تغییر است.
  static String baseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.223.67.222:8000',
  );

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static String? token;
  static String? tenantId;

  static final TenantNotifier tenantChanges = TenantNotifier();

  static const Duration _timeout = Duration(seconds: 30);

  /// کلاینت تزریقی برای تست؛ در اجرای عادی `null` است.
  static http.Client? _testClient;

  static void setHttpClientForTesting(http.Client? client) {
    _testClient = client;
  }

  static http.Client get _client => _testClient ?? http.Client();

  /// کلیدهای ذخیره‌سازی. کدهای قدیمی از `access_token` استفاده می‌کردند،
  /// نسخهٔ استاتیک از `auth_token`؛ هر دو پشتیبانی می‌شوند.
  static const String _tokenKey = 'auth_token';
  static const String _legacyTokenKey = 'access_token';
  static const String _tenantKey = 'tenant_id';

  // ---------------------------------------------------------------- headers

  static Map<String, String> headers({bool auth = true}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (tenantId != null && tenantId!.isNotEmpty) {
      h['X-Tenant-ID'] = tenantId!;
    }
    if (auth && token != null && token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  // ------------------------------------------------------------- lifecycle

  static Future<void> init() async {
    try {
      token = await _storage.read(key: _tokenKey) ??
          await _storage.read(key: _legacyTokenKey);
      tenantId = await _storage.read(key: _tenantKey);
    } catch (_) {
      // در محیط بدون keystore بی‌صدا رد می‌شویم.
    }
    if (tenantId == null || tenantId!.isEmpty) tenantId = 'hatef';
  }

  static Future<String?> getToken() async {
    if (token == null || token!.isEmpty) {
      try {
        token = await _storage.read(key: _tokenKey) ??
            await _storage.read(key: _legacyTokenKey);
      } catch (_) {}
    }
    return token;
  }

  static Future<void> setToken(String? value) async {
    token = value;
    try {
      if (value == null || value.isEmpty) {
        await _storage.delete(key: _tokenKey);
        await _storage.delete(key: _legacyTokenKey);
      } else {
        await _storage.write(key: _tokenKey, value: value);
        await _storage.write(key: _legacyTokenKey, value: value);
      }
    } catch (_) {}
  }

  static Future<void> clearToken() => setToken(null);

  static Future<void> setTenantId(String? value) async {
    tenantId = value;
    try {
      if (value == null || value.isEmpty) {
        await _storage.delete(key: _tenantKey);
      } else {
        await _storage.write(key: _tenantKey, value: value);
      }
    } catch (_) {}
    tenantChanges.notify();
  }

  static Future<void> clearSession() async {
    await clearToken();
    await setTenantId(null);
  }

  // ---------------------------------------------------------------- helpers

  static Uri _uri(String endpoint, [Map<String, dynamic>? query]) {
    final path = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    final uri = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return uri;
    final q = <String, String>{};
    query.forEach((k, v) {
      if (v == null) return;
      q[k] = v.toString();
    });
    return uri.replace(queryParameters: {...uri.queryParameters, ...q});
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

  static dynamic _handle(http.Response response) {
    final data = _decode(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }
    throw ApiException(response.statusCode, data);
  }

  static Future<dynamic> _send(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    bool auth = true,
    Duration? timeout,
  }) async {
    final uri = _uri(endpoint, query);
    final h = headers(auth: auth);
    final payload = body == null ? null : jsonEncode(body);
    final t = timeout ?? _timeout;

    late http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: h).timeout(t);
          break;
        case 'POST':
          response = await _client.post(uri, headers: h, body: payload).timeout(t);
          break;
        case 'PUT':
          response = await _client.put(uri, headers: h, body: payload).timeout(t);
          break;
        case 'PATCH':
          response =
              await _client.patch(uri, headers: h, body: payload).timeout(t);
          break;
        case 'DELETE':
          response = await _client.delete(uri, headers: h).timeout(t);
          break;
        default:
          throw ApiException(0, 'متد نامعتبر: $method');
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, 'اتصال به سرور برقرار نشد: $e');
    }
    return _handle(response);
  }

  // ------------------------------------------------------------ public API

  static Future<dynamic> get(
    String endpoint, {
    Map<String, dynamic>? query,
    bool auth = true,
    Duration? timeout,
  }) =>
      _send('GET', endpoint, query: query, auth: auth, timeout: timeout);

  /// بدنه به‌صورت نام‌دار (`body:`) ارسال می‌شود.
  static Future<dynamic> post(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? query,
    bool auth = true,
    Duration? timeout,
  }) =>
      _send('POST', endpoint,
          body: body, query: query, auth: auth, timeout: timeout);

  static Future<dynamic> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
    Duration? timeout,
  }) =>
      _send('PUT', endpoint, body: body, auth: auth, timeout: timeout);

  static Future<dynamic> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool auth = true,
    Duration? timeout,
  }) =>
      _send('PATCH', endpoint, body: body, auth: auth, timeout: timeout);

  static Future<dynamic> delete(
    String endpoint, {
    bool auth = true,
    Duration? timeout,
  }) =>
      _send('DELETE', endpoint, auth: auth, timeout: timeout);

  /// آپلود فایل (multipart/form-data).
  ///
  /// دو شکل فراخوانی پشتیبانی می‌شود:
  /// * `uploadMultipart(path, field: 'logo', bytes: b, filename: 'x.png')`
  /// * `uploadMultipart(path, fields: {...}, file: File(...), fileFieldKey: 'logo')`
  static Future<dynamic> uploadMultipart(
    String endpoint, {
    String? field,
    Uint8List? bytes,
    String? filename,
    Map<String, String>? fields,
    File? file,
    String? fileFieldKey,
    bool auth = true,
  }) async {
    final uri = _uri(endpoint);
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(headers(auth: auth)..remove('Content-Type'));
    if (fields != null) request.fields.addAll(fields);
    final key = fileFieldKey ?? field ?? 'file';
    if (file != null) {
      request.files.add(await http.MultipartFile.fromPath(key, file.path));
    } else if (bytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(key, bytes, filename: filename ?? 'file'),
      );
    }
    try {
      final streamed = await request.send().timeout(_timeout * 2);
      final response = await http.Response.fromStream(streamed);
      return _handle(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, 'آپلود ناموفق بود: $e');
    }
  }

  // -------------------------------------------------------------- auth/OTP

  /// درخواست کد یک‌بارمصرف. پاسخ معمولاً `{'detail': '...'}` است.
  static Future<dynamic> requestOtp(String mobile) {
    return post(
      '/api/v1/auth/otp/request/',
      body: {'mobile': mobile},
      auth: false,
    );
  }

  /// تأیید کد. توکن را ذخیره می‌کند و پاسخ کامل سرور را برمی‌گرداند.
  static Future<Map<String, dynamic>> verifyOtp(
    String mobile,
    String code,
  ) async {
    final result = await post(
      '/api/v1/auth/otp/verify/',
      body: {'mobile': mobile, 'code': code},
      auth: false,
    );
    final map = (result is Map)
        ? Map<String, dynamic>.from(result)
        : <String, dynamic>{};
    final access = map['access'] ?? map['token'];
    if (access is String && access.isNotEmpty) {
      await setToken(access);
    }
    final school = map['school'] ?? map['school_id'];
    if (school is String && school.isNotEmpty) {
      await setTenantId(school);
    }
    return map;
  }

  static Future<dynamic> me() => get('/api/v1/auth/me/');

  static Future<dynamic> authorizedSchools() =>
      get('/api/v1/auth/schools/', auth: true);

  static Future<dynamic> switchTenant(String schoolCode) async {
    final result = await post(
      '/api/v1/auth/switch-tenant/',
      body: {'school': schoolCode},
    );
    if (result is Map) {
      final access = result['access'] ?? result['token'];
      if (access is String && access.isNotEmpty) await setToken(access);
    }
    await setTenantId(schoolCode);
    return result;
  }

  // ------------------------------------------------------- urgent news/badge
  //
  // مسیرهای واقعی بک‌اند: /api/v1/announcements/{active-urgent,unread-urgent-count,mark-urgent-read}/

  /// آخرین خبر فوری فعال مدرسه؛ در نبود خبر `null` برمی‌گردد.
  static Future<Map<String, dynamic>?> getActiveUrgentNews() async {
    final data = await get('/api/v1/announcements/active-urgent/');
    if (data is! Map) return null;
    final map = Map<String, dynamic>.from(data);
    final body = (map['body'] ?? '').toString().trim();
    if (body.isEmpty) return null;
    return map;
  }

  /// تعداد خبرهای فوری خوانده‌نشده؛ شیئی با فیلد `count` برمی‌گرداند.
  static Future<UrgentUnreadResult> getUnreadUrgentNews() async {
    final data = await get('/api/v1/announcements/unread-urgent-count/');
    if (data is! Map) return const UrgentUnreadResult(count: 0, ids: []);
    final rawCount = data['count'];
    final count = rawCount is int ? rawCount : int.tryParse('$rawCount') ?? 0;
    final rawIds = data['ids'];
    final ids = rawIds is List ? rawIds.toList() : const <dynamic>[];
    return UrgentUnreadResult(count: count, ids: ids);
  }

  /// ثبت تأییدیهٔ مطالعه برای همهٔ خبرهای فوری خوانده‌نشده.
  static Future<dynamic> markUrgentNewsAsRead({List<dynamic>? ids}) => post(
        '/api/v1/announcements/mark-urgent-read/',
        body: {'ids': ids ?? const <dynamic>[]},
      );

  // نام‌های قدیمی‌تر (سازگاری عقب‌رو)
  static Future<dynamic> getUrgentNews() => getActiveUrgentNews();

  static Future<int> getUrgentNewsCount() async =>
      (await getUnreadUrgentNews()).count;

  static Future<dynamic> markUrgentNewsSeen(List<dynamic> ids) =>
      markUrgentNewsAsRead(ids: ids);

  // -------------------------------------------------- idempotent mutations

  /// ارسال تغییر با کلید Idempotency (برای صف آفلاین).
  static Future<dynamic> requestWithIdempotency({
    required String endpoint,
    required String method,
    Map<String, dynamic>? data,
    String? idempotencyKey,
  }) async {
    final uri = _uri(endpoint);
    final h = headers()..['Idempotency-Key'] = idempotencyKey ?? '';
    final payload = data == null ? null : jsonEncode(data);
    late http.Response response;
    try {
      switch (method.toUpperCase()) {
        case 'POST':
          response = await _client.post(uri, headers: h, body: payload).timeout(_timeout);
          break;
        case 'PUT':
          response = await _client.put(uri, headers: h, body: payload).timeout(_timeout);
          break;
        case 'PATCH':
          response = await _client.patch(uri, headers: h, body: payload).timeout(_timeout);
          break;
        case 'DELETE':
          response = await _client.delete(uri, headers: h).timeout(_timeout);
          break;
        default:
          response = await _client.get(uri, headers: h).timeout(_timeout);
      }
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(0, 'اتصال به سرور برقرار نشد: $e');
    }
    return _handle(response);
  }

  // ---------------------------------------------------------- subscriptions

  /// ثبت درخواست اشتراک / آگهی.
  ///
  /// شکل فراخوانی:
  /// `submitSubscriptionRequest(applicantName: ..., nationalId: ..., mobile: ..., schoolName: ..., kind: ...)`
  /// یا با نقشهٔ آماده: `submitSubscriptionRequest(payload: {...})`.
  static Future<bool> submitSubscriptionRequest({
    Map<String, dynamic>? payload,
    String? applicantName,
    String? nationalId,
    String? mobile,
    String? phone,
    String? schoolName,
    String? kind,
    String? details,
    String? referralCode,
  }) async {
    final data = <String, dynamic>{};
    if (payload != null) data.addAll(payload);
    if (applicantName != null) data['applicant_name'] = applicantName;
    if (nationalId != null) data['national_id'] = nationalId;
    final m = (mobile ?? phone ?? '').trim();
    if (m.isNotEmpty) data['mobile'] = m;
    if (schoolName != null) data['school_name'] = schoolName;
    if (kind != null) data['kind'] = kind;
    if (details != null) data['details'] = details;
    if (referralCode != null) data['referral_code'] = referralCode;
    try {
      await post('/api/v1/subscription-requests/', body: data, auth: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ------------------------------------------------- instance compatibility

  /// پل سازگاری: هر فراخوانی نمونه‌ای (`apiClient.get(...)`,
  /// `apiClient.baseUrl`, `apiClient.token` ...) به متد/فیلد استاتیک
  /// هدایت می‌شود.
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName;
    final pos = invocation.positionalArguments;
    final named = invocation.namedArguments;

    Map<String, dynamic>? q() {
      final v = named[#query];
      return v == null ? null : Map<String, dynamic>.from(v as Map);
    }

    Map<String, dynamic>? b() {
      final v = named[#body];
      return v == null ? null : Map<String, dynamic>.from(v as Map);
    }

    bool a() => (named[#auth] as bool?) ?? true;
    Duration? t() => named[#timeout] as Duration?;

    if (invocation.isGetter) {
      switch (name) {
        case #baseUrl:
          return baseUrl;
        case #token:
          return token;
        case #tenantId:
          return tenantId;
        case #tenantChanges:
          return tenantChanges;
      }
    }

    if (invocation.isSetter) {
      final v = pos.isEmpty ? null : pos[0];
      switch (name) {
        case #baseUrl:
          baseUrl = (v as String?) ?? baseUrl;
          return null;
        case #token:
          token = v as String?;
          return null;
        case #tenantId:
          tenantId = v as String?;
          return null;
      }
    }

    switch (name) {
      case #init:
        return ApiClient.init();
      case #getToken:
        return ApiClient.getToken();
      case #setToken:
        return ApiClient.setToken(pos.isEmpty ? null : pos[0] as String?);
      case #clearToken:
        return ApiClient.clearToken();
      case #setTenantId:
        return ApiClient.setTenantId(pos.isEmpty ? null : pos[0] as String?);
      case #clearSession:
        return ApiClient.clearSession();
      case #get:
        return ApiClient.get(pos[0] as String,
            query: q(), auth: a(), timeout: t());
      case #post:
        return ApiClient.post(
            pos[0] as String,
            body: pos.length > 1 && pos[1] is Map
                ? Map<String, dynamic>.from(pos[1] as Map)
                : b(),
            query: q(),
            auth: a(),
            timeout: t());
      case #put:
        return ApiClient.put(
            pos[0] as String,
            body: pos.length > 1 && pos[1] is Map
                ? Map<String, dynamic>.from(pos[1] as Map)
                : b(),
            auth: a(),
            timeout: t());
      case #patch:
        return ApiClient.patch(
            pos[0] as String,
            body: pos.length > 1 && pos[1] is Map
                ? Map<String, dynamic>.from(pos[1] as Map)
                : b(),
            auth: a(),
            timeout: t());
      case #delete:
        return ApiClient.delete(pos[0] as String, auth: a(), timeout: t());
      case #uploadMultipart:
        return ApiClient.uploadMultipart(
          pos[0] as String,
          field: named[#field] as String?,
          bytes: named[#bytes] as Uint8List?,
          filename: named[#filename] as String?,
          fields: named[#fields] == null
              ? null
              : Map<String, String>.from(named[#fields] as Map),
          file: named[#file] as File?,
          fileFieldKey: named[#fileFieldKey] as String?,
          auth: a(),
        );
      case #requestOtp:
        return ApiClient.requestOtp(pos[0] as String);
      case #verifyOtp:
        return ApiClient.verifyOtp(pos[0] as String, pos[1] as String);
      case #me:
        return ApiClient.me();
      case #authorizedSchools:
        return ApiClient.authorizedSchools();
      case #switchTenant:
        return ApiClient.switchTenant(pos[0] as String);
      case #getActiveUrgentNews:
        return ApiClient.getActiveUrgentNews();
      case #getUnreadUrgentNews:
        return ApiClient.getUnreadUrgentNews();
      case #markUrgentNewsAsRead:
        return ApiClient.markUrgentNewsAsRead(
            ids: named[#ids] as List<dynamic>?);
      case #getUrgentNews:
        return ApiClient.getUrgentNews();
      case #getUrgentNewsCount:
        return ApiClient.getUrgentNewsCount();
      case #markUrgentNewsSeen:
        return ApiClient.markUrgentNewsSeen(pos[0] as List<dynamic>);
      case #headers:
        return ApiClient.headers(auth: a());
      case #requestWithIdempotency:
        return ApiClient.requestWithIdempotency(
          endpoint: named[#endpoint] as String,
          method: named[#method] as String,
          data: named[#data] == null
              ? null
              : Map<String, dynamic>.from(named[#data] as Map),
          idempotencyKey: named[#idempotencyKey] as String?,
        );
      case #submitSubscriptionRequest:
        if (pos.isNotEmpty && pos[0] is Map) {
          return ApiClient.submitSubscriptionRequest(
              payload: Map<String, dynamic>.from(pos[0] as Map));
        }
        return ApiClient.submitSubscriptionRequest(
          applicantName: named[#applicantName] as String?,
          nationalId: named[#nationalId] as String?,
          mobile: named[#mobile] as String?,
          phone: named[#phone] as String?,
          schoolName: named[#schoolName] as String?,
          kind: named[#kind] as String?,
          details: named[#details] as String?,
          referralCode: named[#referralCode] as String?,
        );
    }

    return super.noSuchMethod(invocation);
  }
}
