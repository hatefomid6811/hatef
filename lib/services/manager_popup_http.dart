import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

/// پیکربندی اتصال — مقادیر به‌صورت خودکار از پروژه استخراج شده‌اند.
/// در صورت نیاز دستی اصلاح کنید.
class ManagerPopupHttpConfig {
  static String get baseUrl => ApiClient.baseUrl;
  static const String tokenKey = 'access_token';
  static const String authHeader = 'Authorization';
  static const String authPrefix = 'Bearer ';
}

Future<Map<String, dynamic>> managerPopupHttpGetJson(String path) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString(ManagerPopupHttpConfig.tokenKey);
  final uri = Uri.parse('${ManagerPopupHttpConfig.baseUrl}$path');

  final res = await http
      .get(uri, headers: {
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty)
          ManagerPopupHttpConfig.authHeader:
              '${ManagerPopupHttpConfig.authPrefix}$token',
      })
      .timeout(const Duration(seconds: 12));

  if (res.statusCode == 401 || res.statusCode == 403) {
    throw Exception('unauthorized');
  }
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw Exception('http ${res.statusCode}');
  }
  final body = jsonDecode(utf8.decode(res.bodyBytes));
  if (body is! Map<String, dynamic>) throw Exception('bad payload');
  return body;
}
