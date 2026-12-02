fault:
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
}
