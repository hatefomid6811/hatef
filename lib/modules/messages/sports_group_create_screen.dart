import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../widgets/shell_router.dart';

class SportsGroupCreateScreen extends StatefulWidget {
  const SportsGroupCreateScreen({super.key});

  @override
  State<SportsGroupCreateScreen> createState() => _SportsGroupCreateScreenState();
}

class _SportsGroupCreateScreenState extends State<SportsGroupCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _userCodesController = TextEditingController();
  final _gradeController = TextEditingController();
  final _classroomController = TextEditingController();

  String _kind = 'group';
  String _selectionMode = 'all_students';
  bool _isLoading = false;

  Future<void> _submitGroup() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final codes = _selectionMode == 'user_codes'
          ? _userCodesController.text.split(',').map((value) => value.trim()).where((value) => value.isNotEmpty).toSet().toList()
          : <String>[];
      final response = await ApiClient.instance.post('/api/v1/threads/sports-create-group/', {
        'title': _titleController.text.trim(),
        'kind': _kind,
        'selection_mode': _selectionMode,
        'grade_level': _selectionMode == 'grade_section' && _gradeController.text.trim().isNotEmpty
            ? int.tryParse(_gradeController.text.trim()) : null,
        'classroom_section': _selectionMode == 'grade_section' ? _classroomController.text.trim() : null,
        'user_codes': codes,
      });
      if (mounted && response != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('گروه / کانال ورزشی با موفقیت ایجاد شد.')),
        );
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در ایجاد گروه: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _userCodesController.dispose();
    _gradeController.dispose();
    _classroomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShellRouter.insideShell(context) ? null : AppBar(title: const Text('ایجاد گروه و کانال ورزشی'), backgroundColor: const Color(0xFF0F172A)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'نام گروه یا کانال', hintText: 'مثال: تیم منتخب فوتسال دبیرستان', border: OutlineInputBorder()),
                validator: (value) => value == null || value.trim().isEmpty ? 'لطفاً نام گروه را وارد کنید' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _kind,
                decoration: const InputDecoration(labelText: 'نوع محیط ارتباطی', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'group', child: Text('گروه (تعاملی و دوطرفه)')),
                  DropdownMenuItem(value: 'channel', child: Text('کانال (انتشار اخبار و اطلاعیه ورزشی)')),
                ],
                onChanged: (value) => setState(() => _kind = value ?? 'group'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectionMode,
                decoration: const InputDecoration(labelText: 'انتخاب مخاطبان', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'all_students', child: Text('تمام دانش‌آموزان مدرسه')),
                  DropdownMenuItem(value: 'grade_section', child: Text('انتخاب بر اساس پایه تحصیلی و کلاس/شعبه')),
                  DropdownMenuItem(value: 'user_codes', child: Text('ورود دستی کدهای کاربری خاص')),
                ],
                onChanged: (value) => setState(() => _selectionMode = value ?? 'all_students'),
              ),
              const SizedBox(height: 16),
              if (_selectionMode == 'grade_section') ...[
                Row(children: [
                  Expanded(child: TextFormField(controller: _gradeController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'پایه تحصیلی (مثال: 10)', border: OutlineInputBorder()), validator: (value) {
                    if (_selectionMode != 'grade_section') return null;
                    if ((value == null || value.trim().isEmpty) && _classroomController.text.trim().isEmpty) return 'پایه یا کلاس را وارد کنید';
                    if (value != null && value.trim().isNotEmpty && int.tryParse(value.trim()) == null) return 'پایه باید عدد باشد';
                    return null;
                  })),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: _classroomController, decoration: const InputDecoration(labelText: 'کلاس / شعبه (مثال: الف)', border: OutlineInputBorder()))),
                ]),
                const SizedBox(height: 16),
              ],
              if (_selectionMode == 'user_codes') ...[
                TextFormField(controller: _userCodesController, maxLines: 3, decoration: const InputDecoration(labelText: 'کدهای کاربری اعضا (جدا شده با کاما)', hintText: '1001, 1042, 2015', border: OutlineInputBorder()), validator: (value) => value == null || value.split(',').every((item) => item.trim().isEmpty) ? 'حداقل یک کد کاربری وارد کنید' : null),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: _isLoading ? null : _submitGroup,
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('ثبت و تشکیل خودکار گروه / کانال', style: TextStyle(fontSize: 16, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
