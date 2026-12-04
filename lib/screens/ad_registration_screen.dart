// ==============================================================================
// صفحه «ثبت آگهی» — فرم مستقل (جدا از ثبت اشتراک)
// مسیر فایل: hatef_mobile/lib/screens/ad_registration_screen.dart
// ==============================================================================

import 'package:flutter/material.dart';

import '../data/iran_locations.dart';
import '../services/api_client.dart';

class AdRegistrationScreen extends StatefulWidget {
  const AdRegistrationScreen({super.key});

  @override
  State<AdRegistrationScreen> createState() => _AdRegistrationScreenState();
}

class _AdRegistrationScreenState extends State<AdRegistrationScreen> {
  static const Color _accent = Color(0xFFEF6C00);

  static const List<String> _categories = [
    'آموزشی و کنکور',
    'کتاب و لوازم‌التحریر',
    'پوشاک و فرم مدرسه',
    'خدمات مدرسه',
    'سایر موارد',
  ];

  static const List<String> _durations = [
    '۷ روز',
    '۱۵ روز',
    '۳۰ روز',
    '۹۰ روز',
  ];

  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _advertiserController = TextEditingController();
  final _phoneController = TextEditingController();
  final _textController = TextEditingController();

  String _category = _categories.first;
  String _duration = _durations.first;
  String? _selectedProvince;
  String? _selectedCity;
  bool _busy = false;

  @override
  void dispose() {
    _titleController.dispose();
    _advertiserController.dispose();
    _phoneController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProvince == null || _selectedCity == null) {
      _snack('لطفاً استان و شهر محل نمایش آگهی را انتخاب کنید.', false);
      return;
    }

    setState(() => _busy = true);
    final ok = await ApiClient.instance.submitSubscriptionRequest(
      applicantName: _advertiserController.text.trim(),
      mobile: _phoneController.text.trim(),
      schoolName: _titleController.text.trim(),
      kind: 'advertisement',
      details: 'دسته: $_category | مدت: $_duration | '
          'استان: $_selectedProvince | شهر: $_selectedCity | '
          'متن آگهی: ${_textController.text.trim()}',
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      _snack('آگهی شما ثبت شد و پس از تأیید کارشناسان نمایش داده می‌شود.', true);
      _formKey.currentState!.reset();
      setState(() {
        _selectedProvince = null;
        _selectedCity = null;
        _category = _categories.first;
        _duration = _durations.first;
      });
    } else {
      _snack('ثبت آگهی ناموفق بود؛ اتصال اینترنت را بررسی و دوباره تلاش کنید.', false);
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
          title: const Text('ثبت آگهی'),
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
              children: [
                _Header(),
                const SizedBox(height: 18),
                _SectionTitle('مشخصات آگهی'),
                _field(
                  controller: _titleController,
                  label: 'عنوان آگهی',
                  icon: Icons.campaign_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'عنوان آگهی الزامی است.'
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _category,
                  isExpanded: true,
                  decoration: _decoration('دسته‌بندی', Icons.category_rounded),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _textController,
                  label: 'متن کامل آگهی',
                  icon: Icons.article_rounded,
                  maxLines: 5,
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'متن آگهی را کامل‌تر بنویسید (حداقل ۱۰ نویسه).'
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _duration,
                  isExpanded: true,
                  decoration: _decoration('مدت نمایش', Icons.timer_rounded),
                  items: _durations
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) => setState(() => _duration = v ?? _duration),
                ),
                const SizedBox(height: 22),
                _SectionTitle('محل نمایش'),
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
                _SectionTitle('اطلاعات تماس آگهی‌دهنده'),
                _field(
                  controller: _advertiserController,
                  label: 'نام آگهی‌دهنده / کسب‌وکار',
                  icon: Icons.storefront_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'نام آگهی‌دهنده الزامی است.'
                      : null,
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
                const SizedBox(height: 26),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _accent,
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
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      _busy ? 'در حال ارسال…' : 'ثبت آگهی',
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
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEF6C00).withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEF6C00).withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.campaign_rounded,
              color: Color(0xFFEF6C00), size: 30),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تبلیغات در سامانه هاتف',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFEF6C00),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'آگهی شما پس از بررسی کارشناسان، برای خانواده‌ها و مدارس شهر انتخابی نمایش داده می‌شود.',
                  style: TextStyle(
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
