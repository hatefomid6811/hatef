import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:hatef_mobile/services/api_client.dart';

class LiveEventService {
  static const String _base = 'http://10.0.2.2:8000';

  /// ارسال گزارش جدید
  static Future<bool> sendReport({required String title, required String body, File? imageFile, int? schoolId}) async {
    try {
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      final uri = Uri.parse('$_base/api/messages/live-event-report/');
      var request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['title'] = title;
      request.fields['body'] = body;
      if (schoolId != null) request.fields['school_id'] = schoolId.toString();
      if (imageFile != null && await imageFile.exists()) request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) { return false; }
  }

  /// ویرایش گزارش قبلی
  static Future<bool> updateReport({required int reportId, required String title, required String body, File? imageFile}) async {
    try {
      final token = await const FlutterSecureStorage().read(key: 'auth_token');
      final uri = Uri.parse('$_base/api/messages/live-event-report/');
      var request = http.MultipartRequest('PATCH', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['report_id'] = reportId.toString();
      request.fields['title'] = title;
      request.fields['body'] = body;
      if (imageFile != null && await imageFile.exists()) request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      return response.statusCode == 200;
    } catch (e) { return false; }
  }
}
