import "dart:convert";
import "dart:io";

import "package:flutter/foundation.dart";
import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:http/http.dart" as http;

/// کلاینت مشترک HTTP برنامهٔ هاتف.
///
/// طراحی این کلاس «کاملاً استاتیک» است تا همهٔ صفحه‌ها، سرویس‌ها و ویجت‌ها
/// بتوانند بدون تزریق وابستگی از آن استفاده کنند. با این حال سازندهٔ نمونه‌ای
/// ([ApiClient]) هم حفظ شده تا `Provider<ApiClient>` و کدهای قدیمی که نمونه
/// می‌سازند بدون تغییر کار کنند (همهٔ متدها استاتیک‌اند و روی همان وضعیت
/// مشترک کار می‌کنند).
class ApiClient {
  ApiClient({String? baseUrl, String? tenantId}) {
    if (baseUrl != null && baseUrl.trim().isNotEmpty) {
      _baseUrl = _normalizeBaseUrl(baseUrl);
    }
    if (tenantId != null) {
      _applyTenantId(tenantId);
      _tenantConfigured = true;
    }
  }

  static const String defaultTenantId = String.fromEnvironment(
    "TENANT_ID",
    defaultValue: "hatef",
  );
  static const String _defaultBaseUrl = String.fromEnvironment(
    "API_BASE",
    defaultValue: "http://10.0.2.2:8000",
  );
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static http.Client _client = http.Client();
  static String _baseUrl = _normalizeBaseUrl(_defaultBaseUrl);
  static String _tenantId = defaultTenantId;
  static bool _tenantConfigured = false;
  static bool _storageInitialized = false;
  static String? token;

  /// نمونهٔ مشترک کلاینت برای کدهایی که با `ApiClient.instance` کار می‌کنند.
  static final ApiClient instance = ApiClient();

  /// هر بار که مدرسهٔ فعال عوض شود (ورود، اسکن، تغییر دستی) خبر می‌دهد.
  /// صفحه‌هایی که داده‌شان وابسته به مدرسه است با شنیدن این نوتیفایر خود را
  /// بی‌اعتبار می‌کنند.
  static final ValueNotifier<String> tenantChanges =
      ValueNotifier<String>(_tenantId);

  static String get baseUrl => _baseUrl;

  /// Current school slug or school code sent as X-Tenant-ID.
  static String get tenantId => _tenantId;

  /// Replace the active tenant immediately and persist it for the next launch.
  /// Empty values reset to the configured safe default tenant.
  static Future<void> setTenantId(String? value, {bool persist = true}) async {
    _applyTenantId(value ?? "");
    _tenantConfigured = true;
    if (persist) {
      try {
        await _storage.write(key: "tenant_id", value: _tenantId);
      } catch (_) {
        // Keep the in-memory tenant active when secure storage is unavailable.
      }
    }
  }

  static void _applyTenantId(String value) {
    final normalized = value.trim();
    final next = normalized.isEmpty ? _safeDefaultTenantId : normalized;
    if (next == _tenantId) return;
    _tenantId = next;
    if (tenantChanges.value != next) tenantChanges.value = next;
  }

  static String get _safeDefaultTenantId {
    final configured = defaultTenantId.trim();
    return configured.isEmpty ? "hatef" : configured;
  }

  static String _normalizeBaseUrl(String value) =>
      value.trim().replaceFirst(RegExp(r"/+$"), "");

  /// Load the auth token and persisted tenant once. A storage platform that is
  /// unavailable (for example in tests or desktop builds) does not block API use.
  static Future<void> init() async {
    if (_storageInitialized) return;
    try {
      token = await _storage.read(key: "auth_token");
      if (!_tenantConfigured) {
        final storedTenant = await _storage.read(key: "tenant_id");
        if (storedTenant != null && storedTenant.trim().isNotEmpty) {
          _applyTenantId(storedTenant);
        }
      }
    } catch (_) {
      // Secure storage may not be available on every supported runtime.
    } finally {
      _storageInitialized = true;
    }
  }

  /// ذخیرهٔ توکن نشست (حافظه + حافظهٔ امن).
  static Future<void> setToken(String? value, {bool persist = true}) async {
    token = value;
    _storageInitialized = true;
    if (!persist) return;
    try {
      if (value == null || value.isEmpty) {
        await _storage.delete(key: "auth_token");
      } else {
        await _storage.write(key: "auth_token", value: value);
      }
    } catch (_) {
      // Storage may be unavailable; the in-memory token stays valid.
    }
  }

  /// حذف توکن از حافظه (و در صورت persist از حافظهٔ امن).
  static Future<void> clearToken({bool persist = true}) =>
      setToken(null, persist: persist);

  /// خواندن توکن نشست از حافظهٔ امن (برای درخواست‌های Multipart دستی).
  static Future<String?> getToken() async {
    await init();
    return token;
  }

  static Map<String, String> _headers({
    bool auth = true,
    String? idempotencyKey,
  }) =>
      <String, String>{
        "Content-Type": "application/json",
        "X-Tenant-ID": _tenantId,
        if (auth && token != null && token!.isNotEmpty)
          "Authorization": "Bearer $token",
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          "X-Idempotency-Key": idempotencyKey,
      };

  /// هدرهای استاندارد درخواست (برای ساخت دستی MultipartRequest).
  static Future<Map<String, String>> headers() async {
    await init();
    return _headers();
  }

  /// پاک‌سازی کامل نشست: توکن، توکن تازه‌سازی و کش‌های وابسته به مدرسه.
  static Future<void> clearSession() async {
    token = null;
    _storageInitialized = true;
    try {
      await _storage.delete(key: "auth_token");
      await _storage.delete(key: "refresh_token");
      final stored = await _storage.readAll();
      for (final key in stored.keys) {
        final lower = key.toLowerCase();
        if (lower.contains("cache") ||
            lower.contains("school_data") ||
            lower.contains("tenant_data")) {
          await _storage.delete(key: key);
        }
      }
    } catch (_) {
      // Storage may be unavailable; in-memory session is already cleared.
    }
  }

  /// Fetch the schools this user may access (server-authorized memberships only).
  static Future<List<Map<String, dynamic>>> authorizedSchools() async {
    final result = await get("/api/v1/auth/schools/");
    final rows = result is Map ? result["schools"] : null;
    if (rows is! List) return <Map<String, dynamic>>[];
    return rows
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  /// Request an authorized school-scoped token, then atomically update local tenant state.
  static Future<dynamic> switchTenant(String schoolId) async {
    await init();
    final result =
        await post("/api/v1/auth/switch-tenant/", {"school_id": schoolId});
    if (result is! Map ||
        result["access"] is! String ||
        result["school"] is! Map) {
      throw const FormatException("Invalid tenant-switch response");
    }
    final scopedToken = result["access"] as String;
    final school = Map<String, dynamic>.from(result["school"] as Map);
    final tenant = (school["slug"] ?? "").toString();
    if (tenant.trim().isEmpty) {
      throw const FormatException("Missing school slug");
    }
    token = scopedToken;
    try {
      await _storage.write(key: "auth_token", value: scopedToken);
    } catch (_) {}
    await setTenantId(tenant);
    try {
      final refresh = result["refresh"];
      if (refresh is String && refresh.isNotEmpty) {
        await _storage.write(key: "refresh_token", value: refresh);
      }
      final stored = await _storage.readAll();
      for (final key in stored.keys) {
        final lower = key.toLowerCase();
        if ((lower.contains("cache") ||
                lower.contains("school_data") ||
                lower.contains("tenant_data")) &&
            !<String>{"tenant_id"}.contains(lower)) {
          await _storage.delete(key: key);
        }
      }
    } catch (_) {
      // Token and tenant remain updated in memory if cache storage is unavailable.
    }
    return school;
  }

  /// Request an OTP for a mobile number. The configured tenant is sent as X-Tenant-ID.
  static Future<dynamic> requestOtp(String mobile) async {
    await init();
    return await post("/api/v1/auth/otp/request/", {"phone": mobile},
        auth: false);
  }

  /// Verify an OTP and persist the returned JWT credentials.
  static Future<dynamic> verifyOtp(String mobile, String code) async {
    await init();
    final response = await post("/api/v1/auth/otp/verify/", {
      "phone": mobile,
      "code": code,
    }, auth: false);
    if (response is Map && response["access"] != null) {
      token = response["access"].toString();
      try {
        await _storage.write(key: "auth_token", value: token);
        final refresh = response["refresh"];
        if (refresh != null) {
          await _storage.write(key: "refresh_token", value: refresh.toString());
        }
      } catch (_) {
        // Keep the access token in memory when secure storage is unavailable.
      }
    }
    return response;
  }

  /// Complete a staff member's first login using their identity details.
  static Future<dynamic> staffFirstLogin({
    required String nationalId,
    required String firstName,
    required String lastName,
  }) async {
    return post(
      "/api/v1/staff/first-login/",
      {
        "national_id": nationalId,
        "first_name": firstName,
        "last_name": lastName,
      },
      auth: true,
    );
  }

  static Future<dynamic> get(
    String path, {
    bool auth = true,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) async {
    await init();
    final response = await _client.get(
      _uri(path, query: query),
      headers: <String, String>{..._headers(auth: auth), ...?headers},
    );
    return _decodeResponse(response);
  }

  static Future<dynamic> post(
    String path,
    Map<String, dynamic> data, {
    bool auth = true,
    Map<String, dynamic>? query,
  }) async {
    await init();
    final response = await _client.post(
      _uri(path, query: query),
      headers: _headers(auth: auth),
      body: jsonEncode(data),
    );
    return _decodeResponse(response);
  }

  /// درخواست PUT؛ خروجی خام [http.Response] است تا فراخوان بتواند
  /// `statusCode` را بررسی کند.
  static Future<http.Response> put(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    await init();
    return _client.put(
      _uri(path),
      headers: _headers(auth: auth),
      body: jsonEncode(body ?? const <String, dynamic>{}),
    );
  }

  static Future<http.Response> delete(
    String path, {
    Map<String, dynamic>? data,
    bool auth = true,
  }) async {
    await init();
    return _client.delete(
      _uri(path),
      headers: _headers(auth: auth),
      body: data == null ? null : jsonEncode(data),
    );
  }

  /// درخواست ایدمپوتنت (POST/PUT/DELETE) با کلید یکتا برای صف آفلاین.
  static Future<dynamic> requestWithIdempotency({
    required String endpoint,
    required String method,
    Map<String, dynamic>? data,
    String? idempotencyKey,
  }) async {
    await init();
    final headers = _headers(idempotencyKey: idempotencyKey);
    final url = _uri(endpoint);
    final body = jsonEncode(data ?? const <String, dynamic>{});
    http.Response response;
    switch (method.toUpperCase()) {
      case "PUT":
        response = await _client.put(url, headers: headers, body: body);
        break;
      case "DELETE":
        response =
            await _client.delete(url, headers: headers, body: body);
        break;
      case "POST":
      default:
        response =
            await _client.post(url, headers: headers, body: body);
        break;
    }
    return _decodeResponse(response);
  }

  /// ثبت عمومی درخواست اشتراک یا آگهی (همهٔ فیلدهای اختیاری پشتیبانی می‌شوند).
  static Future<dynamic> schoolSkin(String schoolCode) async {
    try {
      return await get('/api/v1/tenants/schools/$schoolCode/skin/', auth: false);
    } catch (_) {
      return null;
    }
  }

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

    putIf("applicant_type", applicantType);
    putIf("applicant_name", applicantName);
    putIf("national_id", nationalId);
    putIf("national_code", nationalCode ?? nationalId);
    putIf("mobile", mobile ?? phone);
    putIf("phone", phone ?? mobile);
    putIf("school_name", schoolName);
    putIf("school_code", schoolCode);
    putIf("kind", kind);
    putIf("description", description ?? details);
    putIf("details", details);
    putIf("province", province);
    putIf("city", city);
    putIf("plan_id", planId);
    putIf("payment_ref", paymentRef);
    putIf("referral_code", referralCode);
    putIf("education_level", educationLevel);
    if (logo != null) data["logo"] = logo;

    try {
      var result = await post(
        "/api/v1/subscription-requests/",
        data,
        auth: false,
      );
      if (result is Map && result.containsKey("error")) {
        result = await post(
          "/api/tenants/register-subscription/",
          data,
          auth: false,
        );
      }
      if (result is! Map) return false;
      return !result.containsKey("error");
    } catch (e) {
      debugPrint("API Error: $e");
      return false;
    }
  }

  /// دریافت متن خبر فوری فعالِ مستأجر فعلی.
  static Future<Map<String, dynamic>?> getActiveUrgentNews() async {
    final data = await get("/api/v1/announcements/active-urgent/");
    if (data is! Map || data["id"] == null) return null;
    return Map<String, dynamic>.from(data);
  }

  /// انتشار متن خبر فوری؛ سرور عنوان ثابت و اطلاعات مدرسه را تعیین می‌کند.
  static Future<Map<String, dynamic>> publishUrgentNews(String body) async {
    final data = await post(
      "/api/v1/announcements/manage-urgent/",
      <String, dynamic>{"body": body},
    );
    if (data is! Map) {
      throw const FormatException("Invalid urgent-news response");
    }
    return Map<String, dynamic>.from(data);
  }

  /// شمارش اعلان‌های فوری خوانده‌نشده در مدرسهٔ فعال.
  static Future<UnreadUrgentNews> getUnreadUrgentNews() async {
    try {
      final data = await get("/api/v1/announcements/unread-urgent-count/");
      if (data is Map) {
        final rawCount = data["count"];
        final count =
            rawCount is int ? rawCount : int.tryParse("$rawCount") ?? 0;
        final rawIds = data["ids"];
        final ids = rawIds is List
            ? rawIds
                .map((e) => e is int ? e : int.tryParse("$e"))
                .whereType<int>()
                .toList(growable: false)
            : const <int>[];
        return UnreadUrgentNews(count: count < 0 ? 0 : count, ids: ids);
      }
    } catch (_) {
      // بی‌صدا: بَج نباید باعث خطای صفحه شود.
    }
    return const UnreadUrgentNews.empty();
  }

  /// ثبت تأییدیه مطالعه برای اعلان‌های فوری خوانده‌نشده (همه یا فقط `ids`).
  static Future<int> markUrgentNewsAsRead({List<int>? ids}) async {
    final data = await post(
      "/api/v1/announcements/mark-urgent-read/",
      ids == null ? const <String, dynamic>{} : <String, dynamic>{"ids": ids},
    );
    if (data is Map) {
      final raw = data["marked"];
      return raw is int ? raw : int.tryParse("$raw") ?? 0;
    }
    return 0;
  }

  /// ارسال Multipart؛ هم `files:` (نقشهٔ فیلد→مسیر/بایت) و هم
  /// `file:`/`fileFieldKey:`/`bytes:`/`filePath:` را پشتیبانی می‌کند.
  static Future<dynamic> uploadMultipart(
    String path, {
    Map<String, dynamic> fields = const <String, dynamic>{},
    Map<String, dynamic>? files,
    String fileFieldKey = "file",
    String? field,
    dynamic file,
    Uint8List? bytes,
    List<int>? byteList,
    String? filename,
    String? filePath,
    bool auth = true,
  }) async {
    await init();
    final request = http.MultipartRequest("POST", _uri(path))
      ..headers.addAll(<String, String>{
        "X-Tenant-ID": _tenantId,
        if (auth && token != null && token!.isNotEmpty)
          "Authorization": "Bearer $token",
      });
    fields.forEach((key, value) {
      if (value != null) request.fields[key] = "$value";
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
      final p = _filePathOf(file);
      if (p != null && p.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(key, p));
      }
    }

    if (files != null) {
      for (final entry in files.entries) {
        final value = entry.value;
        if (value == null) continue;
        if (value is String) {
          if (value.isEmpty) continue;
          request.files
              .add(await http.MultipartFile.fromPath(entry.key, value));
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
          final p = _filePathOf(value);
          if (p != null && p.isNotEmpty) {
            request.files
                .add(await http.MultipartFile.fromPath(entry.key, p));
          }
        }
      }
    }

    final streamed = await _client.send(request);
    return _decodeResponse(await http.Response.fromStream(streamed));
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

  static Uri _uri(String path, {Map<String, dynamic>? query}) {
    final full = path.startsWith("http://") || path.startsWith("https://")
        ? path
        : "$_baseUrl${path.startsWith("/") ? path : "/$path"}";
    final uri = Uri.parse(full);
    if (query == null || query.isEmpty) return uri;
    final merged = <String, String>{...uri.queryParameters};
    query.forEach((key, value) {
      if (value != null) merged[key] = "$value";
    });
    return uri.replace(queryParameters: merged);
  }

  static dynamic _decodeResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw ApiException(response.statusCode, utf8.decode(response.bodyBytes));
  }

  /// Replaces the transport for deterministic API tests or app-level mocking.
  static void setHttpClientForTesting(http.Client client) {
    _client = client;
  }

  static Future<dynamic> getSchoolSkin(String schoolCode) async {
    return await get("/api/v1/tenants/schools/$schoolCode/skin/", auth: false);
  }

  /// پوستهٔ مدرسه؛ ابتدا مسیر مستأجر و در صورت خطا مسیر قدیمی.
  static Future<dynamic> schoolSkin(String schoolCode) async {
    try {
      final data =
          await get("/api/v1/tenants/schools/$schoolCode/skin/", auth: false);
      if (data is Map && data.isNotEmpty) return data;
    } catch (_) {
      // مسیر جایگزین پایین امتحان می‌شود.
    }
    return get("/schools/$schoolCode/", auth: false);
  }
}

/// نتیجهٔ شمارش اعلان‌های فوری خوانده‌نشده.
class UnreadUrgentNews {
  const UnreadUrgentNews({required this.count, required this.ids});

  const UnreadUrgentNews.empty()
      : count = 0,
        ids = const <int>[];

  final int count;
  final List<int> ids;

  bool get hasUnread => count > 0;
}

class ApiException implements Exception {
  const ApiException(this.statusCode, this.body);

  final int statusCode;
  final String body;

  @override
  String toString() => "ApiException($statusCode): $body";
}

/// سازگاری با کدهای موجود: نمونه‌ای از کلاینت که همان API استاتیک را
/// به‌صورت متد نمونه در اختیار می‌گذارد (`ApiClient.instance`).
class ApiClient extends ApiClient {
  ApiClient({super.baseUrl, super.tenantId});

  String get baseUrl => ApiClient.baseUrl;
  String get tenantId => ApiClient.tenantId;
  String? get token => ApiClient.token;
  ValueNotifier<String> get tenantChanges => ApiClient.tenantChanges;

  Future<void> init() => ApiClient.init();
  Future<String?> getToken() => ApiClient.getToken();
  Future<void> setToken(String? value, {bool persist = true}) =>
      ApiClient.setToken(value, persist: persist);
  Future<void> clearToken({bool persist = true}) =>
      ApiClient.clearToken(persist: persist);
  Future<void> setTenantId(String? value, {bool persist = true}) =>
      ApiClient.setTenantId(value, persist: persist);
  Future<void> clearSession() => ApiClient.clearSession();
  Future<Map<String, String>> headers() => ApiClient.headers();

  Future<List<Map<String, dynamic>>> authorizedSchools() =>
      ApiClient.authorizedSchools();
  Future<dynamic> switchTenant(String schoolId) =>
      ApiClient.switchTenant(schoolId);

  Future<dynamic> requestOtp(String mobile) => ApiClient.requestOtp(mobile);
  Future<dynamic> verifyOtp(String mobile, String code) =>
      ApiClient.verifyOtp(mobile, code);
  Future<dynamic> staffFirstLogin({
    required String mobile,
    required String code,
    String? nationalCode,
    String? password,
    String? schoolCode,
  }) =>
      ApiClient.staffFirstLogin(
        mobile: mobile,
        code: code,
        nationalCode: nationalCode,
        password: password,
        schoolCode: schoolCode,
      );

  Future<dynamic> get(
    String path, {
    bool auth = true,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) =>
      ApiClient.get(path, auth: auth, query: query, headers: headers);

  Future<dynamic> post(
    String path,
    Map<String, dynamic> data, {
    bool auth = true,
    Map<String, dynamic>? query,
  }) =>
      ApiClient.post(path, data, auth: auth, query: query);

  Future<http.Response> put(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) =>
      ApiClient.put(path, body: body, auth: auth);

  Future<http.Response> delete(
    String path, {
    Map<String, dynamic>? data,
    bool auth = true,
  }) =>
      ApiClient.delete(path, data: data, auth: auth);

  Future<dynamic> requestWithIdempotency(
    String endpoint, {
    String method = "POST",
    Map<String, dynamic>? data,
    String? idempotencyKey,
  }) =>
      ApiClient.requestWithIdempotency(
        endpoint,
        method: method,
        data: data,
        idempotencyKey: idempotencyKey,
      );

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
    String? educationLevel,
    Object? logo,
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
        educationLevel: educationLevel,
        logo: logo,
      );

  Future<Map<String, dynamic>?> getActiveUrgentNews() =>
      ApiClient.getActiveUrgentNews();
  Future<Map<String, dynamic>> publishUrgentNews(String body) =>
      ApiClient.publishUrgentNews(body);
  Future<UnreadUrgentNews> getUnreadUrgentNews() =>
      ApiClient.getUnreadUrgentNews();
  Future<int> markUrgentNewsAsRead({List<int>? ids}) =>
      ApiClient.markUrgentNewsAsRead(ids: ids);

  Future<dynamic> uploadMultipart(
    String path, {
    Map<String, dynamic> fields = const <String, dynamic>{},
    Map<String, dynamic>? files,
    String fileFieldKey = "file",
    String? field,
    dynamic file,
    Uint8List? bytes,
    List<int>? byteList,
    String? filename,
    String? filePath,
    bool auth = true,
  }) =>
      ApiClient.uploadMultipart(
        path,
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

  Future<dynamic> getSchoolSkin(String schoolCode) =>
      ApiClient.getSchoolSkin(schoolCode);
  Future<dynamic> schoolSkin(String schoolCode) =>
      ApiClient.schoolSkin(schoolCode);
}
