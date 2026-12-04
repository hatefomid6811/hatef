// ==============================================================================
// صفحه «ثبت اشتراک مدرسه» — فرم مستقل (جدا از ثبت آگهی)
// مسیر فایل: hatef_mobile/lib/screens/subscription_registration_screen.dart
// ==============================================================================

import 'package:flutter/material.dart';

import '../data/iran_locations.dart';
import '../services/api_client.dart';

class SubscriptionRegistrationScreen extends StatefulWidget {
  const SubscriptionRegistrationScreen({super.key});

  @override
  State<SubscriptionRegistrationScreen> createState() =>
      _SubscriptionRegistrationScreenState();
}

class _SubscriptionRegistrationScreenState
    extends State<SubscriptionRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _schoolNameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _referralController = TextEditingController();
  final _detailsController = TextEditingController();

  String? _selectedProvince;
  String? _selectedCity;
  bool _busy = false;

  @override
  void dispose() {
    _schoolNameController.dispose();
    _fullNameController.dispose();
    _nationalIdController.dispose();
    _phoneController.dispose();
    _referralController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProvince == null || _selectedCity == null) {
      _snack('لطفاً استان و شهر مدرسه را انتخاب کنید.', false);
      return;
    }

    setState(() => _busy = true);
    final ok = await ApiClient.instance.submitSubscriptionRequest(
      applicantName: _fullNameController.text.trim(),
      nationalId: _nationalIdController.text.trim(),
      mobile: _phoneController.text.trim(),
      schoolName: _schoolNameController.text.trim(),
      kind: 'subscription',
      details:
          'استان: $_selectedProvince | شهر: $_selectedCity | ${_detailsController.text.trim()}',
      referralCode: _referralController.text.trim().isEmpty
          ? null
          : _referralController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      _snack('درخواست اشتراک با موفقیت ثبت شد. کارشناسان هاتف با شما تماس می‌گیرند.', true);
      _formKey.currentState!.reset();
      setState(() {
        _selectedProvince = null;
        _selectedCity = null;
      });
    } else {
      _snack('ثبت درخواست ناموفق بود؛ اتصال اینترنت و اطلاعات را بررسی کنید.', false);
    }
  }

  void _snack(String text, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: success ? const Color(0xFF0B5B3B) : Colors.red.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cities = _selectedProvince == null
        ? const <String>[]
        : iranProvinceCities[_selectedProvince!] ?? const <String>[];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F8FA),
        appBar: AppBar(
          title: const Text('ثبت اشتراک مدرسه'),
          backgroundColor: const Color(0xFF0B5B3B),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
              children: [
                _Header(
                  icon: Icons.workspace_premium_rounded,
                  color: const Color(0xFF0B5B3B),
                  title: 'اشتراک سامانه هاتف',
                  subtitle:
                      'پس از ثبت این فرم، کارشناسان ما برای فعال‌سازی پنل مدرسه و تعیین سطح اشتراک با شما تماس می‌گیرند.',
                ),
                const SizedBox(height: 18),
                _SectionTitle('اطلاعات مدرسه'),
                _field(
                  controller: _schoolNameController,
                  label: 'نام مدرسه',
                  icon: Icons.school_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'نام مدرسه الزامی است.'
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _selectedProvince,
                  isExpanded: true,
                  decoration: _decoration('استان', Icons.location_city_rounded),
                  items: iranProvinces
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setState(() {
                    _selectedProvince = v;
                    _selectedCity = null;
                  }),
                  validator: (v) => v == null ? 'استان را انتخاب کنید.' : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _selectedCity,
                  isExpanded: true,
                  decoration: _decoration('شهر', Icons.map_rounded),
                  items: cities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: _selectedProvince == null
                      ? null
                      : (v) => setState(() => _selectedCity = v),
                  validator: (v) => v == null ? 'شهر را انتخاب کنید.' : null,
                ),
                const SizedBox(height: 22),
                _SectionTitle('اطلاعات متقاضی'),
                _field(
                  controller: _fullNameController,
                  label: 'نام و نام خانوادگی',
                  icon: Icons.person_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'نام و نام خانوادگی الزامی است.'
                      : null,
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _nationalIdController,
                  label: 'کد ملی (۱۰ رقم)',
                  icon: Icons.badge_rounded,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.length != 10) return 'کد ملی باید دقیقاً ۱۰ رقم باشد.';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _phoneController,
                  label: 'شماره همراه',
                  icon: Icons.phone_android_rounded,
                  keyboardType: TextInputType.phone,
                  maxLength: 11,
                  validator: (v) {
                    final s = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    if (s.length != 11 || !s.startsWith('09')) {
                      return 'شماره همراه باید ۱۱ رقم و با ۰۹ شروع شود.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _referralController,
                  label: 'کد معرف (اختیاری)',
                  icon: Icons.card_giftcard_rounded,
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isNotEmpty && s.length < 4) return 'کد معرف نامعتبر است.';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _detailsController,
                  label: 'توضیحات تکمیلی (اختیاری)',
                  icon: Icons.notes_rounded,
                  maxLines: 4,
                ),
                const SizedBox(height: 26),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0B5B3B),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _busy ? null : _submit,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      _busy ? 'در حال ارسال…' : 'ثبت درخواست اشتراک',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int? maxLength,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      maxLines: maxLines,
      validator: validator,
      decoration: _decoration(label, icon).copyWith(
        counterText: '',
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.7,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: Color(0xFF111827),
        ),
      ),
    );
  }
}
