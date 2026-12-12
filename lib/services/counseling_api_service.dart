import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_client.dart';

/// سرویس بارگذاری محتوای ماژول‌های رسانه (گالری، نشریه دیجیتال، روزنامه دیواری، پادکست).
///
/// این سرویس روی همان زیرساخت احراز هویت [ApiClient] سوار می‌شود
/// (هدرهای `X-Tenant-ID` و `Authorization: Bearer ...`) و درخواست را به صورت
/// `multipart/form-data` ارسال می‌کند؛ چون ممکن است بیش از یک فایل (صفحات نشریه)
/// همراه درخواست باشد، از `http.MultipartRequest` مستقیم استفاده می‌کنیم.
class CounselingApiService {
  const CounselingApiService();

  /// ارسال محتوای یک ماژول به سرور.
  ///
  /// - [endpoint] مسیر نسبی یا کامل API (مثلاً `/api/v1/media/galleries/`).
  /// - [fields] فیلدهای متنی فرم.
  /// - [file] فایل اصلی (تصویر یا صوت).
  /// - [multipleFiles] چند فایل (صفحات نشریه دیجیتال).
  /// - [idempotencyKey] کلید یکتای جلوگیری از ثبت تکراری.
  Future<dynamic> submitModuleContent({
    required String endpoint,
    Map<String, dynamic> fields = const {},
    File? file,
    List<File>? multipleFiles,
    String? idempotencyKey,
  }) async {
    await ApiClient.init();
    final token = await ApiClient.getToken();

    final uri = Uri.parse(
      endpoint.startsWith('http://') || endpoint.startsWith('https://')
          ? endpoint
          : '${ApiClient.baseUrl}${endpoint.startsWith('/') ? '' : '/'}$endpoint',
    );

    final request = http.MultipartRequest('POST', uri)
      ..headers.addAll(<String, String>{
        'X-Tenant-ID': ApiClient.tenantId,
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'X-Idempotency-Key': idempotencyKey,
      })
      ..fields.addAll(<String, String>{
        for (final entry in fields.entries)
          entry.key: entry.value?.toString() ?? '',
      });

    if (file != null) {
      request.files.add(await http.MultipartFile.fromPath('file', file.path));
    }

    if (multipleFiles != null) {
      for (final item in multipleFiles) {
        request.files
            .add(await http.MultipartFile.fromPath('files', item.path));
      }
    }

    final streamed = await http.Client().send(request);
    final response = await http.Response.fromStream(streamed);
    final body = response.bodyBytes.isEmpty
        ? ''
        : utf8.decode(response.bodyBytes, allowMalformed: true);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body.isEmpty) return null;
      try {
        return jsonDecode(body);
      } catch (_) {
        return body;
      }
    }

    throw ApiException(response.statusCode, body);
  }
}
