import 'dart:io';

import 'api_client.dart';

/// سرویس ارسال محتوای ماژول‌های رسانه‌ای (گالری، نشریه، روزنامه دیواری، پادکست).
///
/// همهٔ درخواست‌ها از طریق [ApiClient] و با هدرهای استاندارد هاتف
/// (شامل `X-Tenant-ID` و توکن نشست) ارسال می‌شوند.
class CounselingApiService {
  const CounselingApiService();

  /// ارسال یک محتوا همراه با فایل اصلی و (اختیاری) چند فایل پیوست.
  ///
  /// [endpoint] مسیر نسبی API است، مثلاً `/api/v1/media/galleries/`.
  Future<dynamic> submitModuleContent({
    required String endpoint,
    required Map<String, dynamic> fields,
    File? file,
    List<File>? multipleFiles,
    String fileFieldKey = 'file',
    String? idempotencyKey,
  }) async {
    final Map<String, String> stringFields = <String, String>{
      for (final MapEntry<String, dynamic> e in fields.entries)
        e.key: e.value?.toString() ?? '',
    };

    dynamic last;
    // فایل اصلی
    last = await ApiClient.uploadMultipart(
      endpoint,
      fields: stringFields,
      file: file,
      fileFieldKey: fileFieldKey,
    );

    // پیوست‌های اضافی (در صورت وجود) با همان کلید فایل ارسال می‌شوند.
    if (multipleFiles != null) {
      for (final File f in multipleFiles) {
        last = await ApiClient.uploadMultipart(
          endpoint,
          fields: stringFields,
          file: f,
          fileFieldKey: fileFieldKey,
        );
      }
    }
    return last;
  }
}
