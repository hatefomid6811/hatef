import 'dart:io';
import 'package:http/http.dart' as http;
import '../../services/api_client.dart';

class TeacherWorkbenchService {
  Future<Map<String, dynamic>> fetchWorkbenchStats({String? gradeLevel}) async {
    final query = gradeLevel == null || gradeLevel.isEmpty ? '' : '?grade_level=${Uri.encodeQueryComponent(gradeLevel)}';
    final result = await ApiClient.instance.get('/api/education/assignments/workbench_stats/$query');
    return result is Map<String, dynamic> ? result : <String, dynamic>{'results': result};
  }

  Future<bool> createAssignment({required int schoolId, required String title, required String description, required String gradeLevel, required String classroomSection, required String deadline, File? attachmentFile}) async {
    final uri = Uri.parse('${ApiClient.instance.baseUrl}/api/education/assignments/');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(await ApiClient.instance.headers());
    request.fields.addAll({'school_id': '$schoolId', 'title': title, 'description': description, 'grade_level': gradeLevel, 'classroom_section': classroomSection, 'deadline': deadline});
    if (attachmentFile != null) request.files.add(await http.MultipartFile.fromPath('attachment', attachmentFile.path));
    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode < 200 || response.statusCode >= 300) throw Exception('خطا در ثبت تکلیف: ${response.statusCode} ${response.body}');
    return true;
  }

  Future<bool> createTeacherThread({required int schoolId, required String title, required String threadType, String? gradeLevel, String? classroomSection, required String audienceType, List<String>? customCodes}) async {
    await ApiClient.instance.post('/api/messages/teacher/create-thread/', {'school_id': schoolId, 'title': title, 'thread_type': threadType, 'audience_type': audienceType, if (gradeLevel != null) 'grade_level': gradeLevel, if (classroomSection != null) 'classroom_section': classroomSection, if (customCodes != null && customCodes.isNotEmpty) 'custom_codes': customCodes});
    return true;
  }

  Future<bool> sendParentReport({required int schoolId, required String studentName, required String report}) async {
    await ApiClient.instance.post('/api/education/parent-reports/', {'school_id': schoolId, 'student_name': studentName, 'report': report});
    return true;
  }
}
