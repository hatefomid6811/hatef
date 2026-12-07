// دستور و سورس کامل برای جای‌گذاری در فایل hatef_mobile/lib/widgets/school_onboarding_overlay.dart

import 'package:flutter/material.dart';
import '../services/school_onboarding_api.dart';
import '../utils/school_code_validator.dart';

class SchoolOnboardingOverlay extends StatefulWidget {
  final String schoolCode;
  final VoidCallback onCompleted;

  const SchoolOnboardingOverlay({
    super.key,
    required this.schoolCode,
    required this.onCompleted,
  });

  @override
  State<SchoolOnboardingOverlay> createState() => _SchoolOnboardingOverlayState();
}

class _SchoolOnboardingOverlayState extends State<SchoolOnboardingOverlay> {
  final _formKey = GlobalKey<FormState>();
  final _api = SchoolOnboardingApi();

  String _selectedRole = 'student'; // 'student', 'parent', 'staff'
  
  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();
  
  // Student specific
  final _gradeController = TextEditingController();
  final _classNameController = TextEditingController();
  String? _selectedTrack; // theoretical, technical, vocational
  final _fieldStudyController = TextEditingController();

  // Parent specific
  final _childNationalIdController = TextEditingController();

  // Staff specific
  final _staffRoleController = TextEditingController();
  final _staffSecretCodeController = TextEditingController();

  bool _isSubmitting = false;
  bool _registrationConfirmed = false;
  String? _errorMessage;

  static final _nationalIdPattern = RegExp(r'^[0-9]{10}$');
  static final _phonePattern = RegExp(r'^09[0-9]{9}$');

  String? _validateNationalId(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'تکمیل این قسمت الزامی است.';
    if (!_nationalIdPattern.hasMatch(v)) return 'کد ملی باید دقیقاً ۱۰ رقم انگلیسی باشد.';
    return null;
  }

  String? _validatePhone(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'تکمیل این قسمت الزامی است.';
    if (!_phonePattern.hasMatch(v)) return 'شماره تماس باید با ۰۹ شروع شود و یازده رقم باشد.';
    return null;
  }

  String? _required(String? value) {
    if ((value ?? '').trim().isEmpty) return 'تکمیل این قسمت الزامی است.';
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final data = <String, dynamic>{
        'role': _selectedRole,
        'school_code': widget.schoolCode,
        'full_name': _fullNameController.text.trim(),
        'id_national': _nationalIdController.text.trim(),
        'phone': _phoneController.text.trim(),
      };

      if (_selectedRole == 'student') {
        data['grade'] = _gradeController.text.trim();
        data['class_name'] = _classNameController.text.trim();
        if (_selectedTrack != null) {
          data['track_study'] = _selectedTrack;
        }
        if (_fieldStudyController.text.trim().isNotEmpty) {
          data['field_study'] = _fieldStudyController.text.trim();
        }
      } else if (_selectedRole == 'parent') {
        data['id_national_child'] = _childNationalIdController.text.trim();
      } else if (_selectedRole == 'staff') {
        data['staff_role'] = _staffRoleController.text.trim();
        data['staff_secret_code'] = _staffSecretCodeController.text.trim();
      }

      final result = await _api.registerOnboarding(data);
      if (result['is_active'] == true || result['matched'] == true) {
        setState(() {
          _registrationConfirmed = true;
        });
        widget.onCompleted();
      } else {
        setState(() {
          _errorMessage = result['reason'] == 'pending'
              ? 'اطلاعات دریافت شد و در انتظار تایید نهایی است.'
              : 'خطا در تایید اطلاعات. لطفاً مجدداً بررسی کنید.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'خطا در ارتباط با سرور: $e';
      });
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fieldsEnabled = !_isSubmitting && !_registrationConfirmed;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        color: Colors.white,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'ثبت‌نام و آنبوردینگ مدرسه هاتف',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1B365D)),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                // انتخاب نقش
                Row(
                  children: [
                    _buildRoleBtn('student', 'دانش‌آموز'),
                    const SizedBox(width: 8),
                    _buildRoleBtn('parent', 'اولیا'),
                    const SizedBox(width: 8),
                    _buildRoleBtn('staff', 'کادر مدرسه'),
                  ],
                ),
                const SizedBox(height: 20),
                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 15),
                    color: Colors.red.shade50,
                    child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                  ),
                // فیلدهای مشترک
                TextFormField(
                  controller: _fullNameController,
                  enabled: fieldsEnabled,
                  decoration: const InputDecoration(labelText: 'نام و نام خانوادگی'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nationalIdController,
                  enabled: fieldsEnabled,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'کد ملی (۱۰ رقم)'),
                  validator: _validateNationalId,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  enabled: fieldsEnabled,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'شماره همراه (09xxxxxxxxx)'),
                  validator: _validatePhone,
                ),
                const SizedBox(height: 12),
                
                // فیلدهای دانش‌آموز
                if (_selectedRole == 'student') ...[
                  TextFormField(
                    controller: _gradeController,
                    enabled: fieldsEnabled,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'پایه تحصیلی (۱ تا ۱۲)'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _classNameController,
                    enabled: fieldsEnabled,
                    decoration: const InputDecoration(labelText: 'نام کلاس / بخش'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _selectedTrack,
                    decoration: const InputDecoration(labelText: 'شاخه تحصیلی (ویژه پایه‌های ۱۰ تا ۱۲)'),
                    items: const [
                      DropdownMenuItem(value: 'theoretical', child: Text('نظری')),
                      DropdownMenuItem(value: 'technical', child: Text('فنی‌حرفه‌ای')),
                      DropdownMenuItem(value: 'vocational', child: Text('کاردانش')),
                    ],
                    onChanged: fieldsEnabled ? (val) => setState(() => _selectedTrack = val) : null,
                  ),
                  const SizedBox(height: 12),
                  if (_selectedTrack == 'theoretical' || _selectedTrack == 'technical' || _selectedTrack == 'vocational')
                    TextFormField(
                      controller: _fieldStudyController,
                      enabled: fieldsEnabled,
                      decoration: const InputDecoration(labelText: 'عنوان دقیق رشته (مثلاً ریاضی، تجربی و...)'),
                    ),
                ],

                // فیلدهای اولیا
                if (_selectedRole == 'parent') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _childNationalIdController,
                    enabled: fieldsEnabled,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'کد ملی فرزند (۱۰ رقم)'),
                    validator: _validateNationalId,
                  ),
                ],

                // فیلدهای پرسنل
                if (_selectedRole == 'staff') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _staffRoleController,
                    enabled: fieldsEnabled,
                    decoration: const InputDecoration(labelText: 'سمت (teacher, vp, principal و...)'),
                    validator: _required,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _staffSecretCodeController,
                    enabled: fieldsEnabled,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'کد امنیتی / توکن HMAC کادر'),
                    validator: _required,
                  ),
                ],

                const SizedBox(height: 30),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF24A148),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: fieldsEnabled ? _submit : null,
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _registrationConfirmed ? 'ثبت‌نام با موفقیت انجام شد' : 'ثبت اطلاعات و تایید',
                          style: const TextStyle(fontSize: 16, color: Colors.white),
                        ),
                ),
              ],
            ),
          ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleBtn(String roleKey, String label) {
    final isSelected = _selectedRole == roleKey;
    return Expanded(
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? const Color(0xFF1B365D) : Colors.grey.shade200,
          foregroundColor: isSelected ? Colors.white : Colors.black87,
        ),
        onPressed: (!_isSubmitting && !_registrationConfirmed)
            ? () => setState(() => _selectedRole = roleKey)
            : null,
        child: Text(label, style: const TextStyle(fontSize: 13)),
      ),
    );
  }
}
