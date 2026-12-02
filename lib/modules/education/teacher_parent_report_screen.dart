import 'package:flutter/material.dart';
import '../../utils/app_ui_standards.dart';
import '../../widgets/subpage_layout.dart';
import 'teacher_workbench_service.dart';

class TeacherParentReportScreen extends StatefulWidget {
  final int schoolId;
  const TeacherParentReportScreen({super.key, required this.schoolId});
  @override
  State<TeacherParentReportScreen> createState() => _TeacherParentReportScreenState();
}

class _TeacherParentReportScreenState extends State<TeacherParentReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _student = TextEditingController();
  final _report = TextEditingController();
  final _service = TeacherWorkbenchService();
  bool _isLoading = false;
  String? _error;

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      await _service.sendParentReport(schoolId: widget.schoolId, studentName: _student.text.trim(), report: _report.text.trim());
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('گزارش برای والدین ارسال شد.'))); Navigator.pop(context, true); }
    } catch (e) { if (mounted) setState(() => _error = e.toString()); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  @override
  void dispose() { _student.dispose(); _report.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => SubpageLayout(title: 'گزارش به والدین', body: Form(key: _formKey, child: ListView(padding: const EdgeInsets.all(16), children: [
    if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
    TextFormField(controller: _student, decoration: AppUiStandards.inputDecoration('نام دانش‌آموز', icon: Icons.person), validator: (v) => v == null || v.trim().isEmpty ? 'نام دانش‌آموز را وارد کنید' : null),
    const SizedBox(height: 16),
    TextFormField(controller: _report, maxLines: 6, decoration: AppUiStandards.inputDecoration('متن گزارش', icon: Icons.description), validator: (v) => v == null || v.trim().isEmpty ? 'متن گزارش را وارد کنید' : null),
    const SizedBox(height: 24),
    SizedBox(height: 50, child: ElevatedButton(onPressed: _isLoading ? null : _submit, child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('ارسال گزارش'))),
  ])));
}
