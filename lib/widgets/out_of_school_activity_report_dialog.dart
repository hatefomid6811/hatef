import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:hatef_mobile/services/api_client.dart';

class OutOfSchoolActivityReportDialog extends StatefulWidget {
  final String roleTitle; // 'معاون'، 'مشاور'، 'دبیر'، 'دبیر ورزش'

  const OutOfSchoolActivityReportDialog({
    Key? key,
    required this.roleTitle,
  }) : super(key: key);

  @override
  State<OutOfSchoolActivityReportDialog> createState() =>
      _OutOfSchoolActivityReportDialogState();
}

class _OutOfSchoolActivityReportDialogState
    extends State<OutOfSchoolActivityReportDialog> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  File? _selectedImage;
  bool _isSubmitting = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.camera, // یا ImageSource.gallery
      imageQuality: 75,
    );
    if (picked != null) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  Future<void> _submitReport() async {
    if (_titleController.text.trim().isEmpty ||
        _descController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لطفاً عنوان و شرح گزارش را وارد کنید.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final token = await ApiClient.instance.getToken();
      final uri = Uri.parse('${ApiClient.instance.baseUrl}/api/v1/activities/out-of-school-report/');
      
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['title'] = _titleController.text.trim()
        ..fields['description'] = _descController.text.trim()
        ..fields['reporter_role'] = widget.roleTitle;

      if (_selectedImage != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'image',
          _selectedImage!.path,
        ));
      }

      final response = await request.send();

      if (response.statusCode == 200 || response.statusCode == 201) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('گزارش با موفقیت برای مدیر و کانال‌های مدرسه ارسال شد.')),
        );
      } else {
        throw Exception('خطا در ارسال گزارش');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در ارسال: $e')),
      );
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.camera_alt_outlined, color: Colors.blue),
            SizedBox(width: 8),
            Text('گزارش لحظه‌ای فعالیت خارج از مدرسه', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'عنوان (مثلاً اردو / مسابقات)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'شرح رویداد و وضعیت دانش‌آموزان',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: _pickImage,
                child: Container(
                  height: 130,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey.shade100,
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(_selectedImage!, fit: BoxFit.cover),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo, size: 36, color: Colors.grey),
                            SizedBox(height: 6),
                            Text('عکس رویداد را انتخاب یا ثبت کنید', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submitReport,
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('ارسال و انتشار لحظه‌ای'),
          ),
        ],
      ),
    );
  }
}
