import 'dart:io';

import 'api_client.dart';

/// سرویس ارسال محتوا برای ماژول‌های رسانه (گالری، نشریه دیجیتال، روزنامه دیواری، پادکست).
class CounselingApiService {
  CounselingApiService({ApiClientInstance? client}) : _client = client ?? ApiClient.instance;

  final ApiClientInstance _client;

  Future<dynamic> submitModuleContent({
    required String endpoint,
    required Map<String, dynamic> fields,
    File? file,
    List<File>? multipleFiles,
    String? idempotencyKey,
  }) async {
    final Map<String, dynamic> payload = Map<String, dynamic>.from(fields);
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      payload['idempotency_key'] = idempotencyKey;
    }

    final Map<String, dynamic> files = <String, dynamic>{};
    if (file != null) files['file'] = file.path;
    if (multipleFiles != null && multipleFiles.isNotEmpty) {
      files['files'] = multipleFiles.map((f) => f.path).toList();
    }

    return _client.uploadMultipart(
      endpoint,
      fields: payload,
      files: files.isEmpty ? null : files,
    );
  }
}
