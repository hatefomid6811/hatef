import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../utils/app_ui_standards.dart';
import '../../widgets/subpage_layout.dart';
import 'teacher_workbench_service.dart';

class TeacherWorkbenchFormScreen extends StatefulWidget {
  final int schoolId;
  const TeacherWorkbenchFormScreen({super.key, required this.schoolId});
  @override
  State<TeacherWorkbenchFormScreen> createState() => _TeacherWorkbenchFormScreenState();
}

class _TeacherWorkbenchFormScreenState extends State<TeacherWorkbenchFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  bool _loading = false;
  String? _grade, _section, _fileError, _error;
  File? _file;
  final _service = TeacherWorkbenchService();

  void _gradeChanged(String? value) => setState(() { _grade = value; _section = null; });
  Future<void> _pickFile() async {
    setState(() => _fileError = null);
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf','jpg','jpeg','png']);
      if (result == null) return;
      final path = result.files.single.path;
      if (path == null) { setState(() => _fileError = 'مسیر فایل در دسترس نیست.'); return; }
      final file = File(path);
      if (await file.length() > 10 * 1024 * 1024) { setState(() => _fileError = 'حداکثر حجم فایل ۱۰ مگابایت است.'); return; }
      if (mounted) setState(() => _file = file);
    } catch (_) { if (mounted) setState(() => _fileError = 'خطا در انتخاب فایل.'); }
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await _service.createAssignment(schoolId: widget.schoolId, title: _title.text.trim(), description: _description.text.trim(), gradeLevel: _grade!, classroomSection: _section!, deadline: '1405/09/30', attachmentFile: _file);
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تکلیف با موفقیت ثبت شد.'))); Navigator.pop(context, true); }
    } catch (e) { if (mounted) setState(() => _error = e.toString()); }
    finally { if (mounted) setState(() => _loading = false); }
  }

  @override
  void dispose() { _title.dispose(); _description.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => SubpageLayout(title: 'ثبت تکلیف جدید میز کار', body: Form(key: _formKey, child: ListView(padding: const EdgeInsets.all(16), children: [
    if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
    TextFormField(controller: _title, decoration: AppUiStandards.inputDecoration('عنوان تکلیف', icon: Icons.title), validator: (v) => v == null || v.trim().isEmpty ? 'وارد کردن عنوان الزامی است' : null),
    const SizedBox(height: 16),
    TextFormField(controller: _description, maxLines: 4, decoration: AppUiStandards.inputDecoration('توضیحات و جزئیات', icon: Icons.description), validator: (v) => v == null || v.trim().isEmpty ? 'وارد کردن توضیحات الزامی است' : null),
    const SizedBox(height: 16),
    DropdownButtonFormField<String>(value: _grade, decoration: AppUiStandards.inputDecoration('پایه تحصیلی', icon: Icons.school), items: List.generate(12, (i) => DropdownMenuItem(value: '${i+1}', child: Text('پایه ${i+1}'))), onChanged: _gradeChanged, validator: (v) => v == null ? 'انتخاب پایه الزامی است' : null),
    const SizedBox(height: 16),
    DropdownButtonFormField<String>(value: _section, decoration: AppUiStandards.inputDecoration('شعبه کلاس', icon: Icons.class_), items: const [DropdownMenuItem(value:'الف',child:Text('شعبه الف')),DropdownMenuItem(value:'ب',child:Text('شعبه ب')),DropdownMenuItem(value:'ج',child:Text('شعبه ج'))], onChanged: (v) => setState(() => _section = v), validator: (v) => v == null ? 'انتخاب شعبه الزامی است' : null),
    const SizedBox(height: 16),
    Row(children: [ElevatedButton.icon(onPressed: _loading ? null : _pickFile, icon: const Icon(Icons.attach_file), label: const Text('انتخاب PDF یا تصویر')), const SizedBox(width: 10), Expanded(child: Text(_file?.path.split('/').last ?? 'بدون فایل', overflow: TextOverflow.ellipsis)), if (_file != null) IconButton(onPressed: () => setState(() => _file = null), icon: const Icon(Icons.close), tooltip: 'حذف فایل')]),
    if (_fileError != null) Text(_fileError!, style: const TextStyle(color: Colors.red)),
    const SizedBox(height: 24),
    SizedBox(height: 50, child: ElevatedButton(onPressed: _loading ? null : _submit, child: _loading ? const CircularProgressIndicator() : const Text('ثبت و انتشار تکلیف'))),
  ])));
}
