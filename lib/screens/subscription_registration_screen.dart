// ==============================================================================
// صفحه «ثبت اشتراک مدرسه» — فقط اشتراک (بدون انتخاب نوع درخواست)
// مسیر فایل: hatef_mobile/lib/screens/subscription_registration_screen.dart
// ==============================================================================

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../data/iran_locations.dart';
import '../services/api_client.dart';

class SubscriptionRegistrationScreen extends StatefulWidget {
  const SubscriptionRegistrationScreen({super.key});

  @override
  State<SubscriptionRegistrationScreen> createState() => _SubscriptionRegistrationScreenState();
}

class _SubscriptionRegistrationScreenState extends State<SubscriptionRegistrationScreen> {
  static const Color _accent = Color(0xFFEF6C00);
  static const String _title = 'ثبت اشتراک مدرسه';

  final _formKey = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _referralController = TextEditingController();
  final _detailsController = TextEditingController();

  final Map<String, List<String>> _provinceCities = iranProvinceCities;

  String? _selectedProvince;
  String? _selectedCity;

  Uint8List? _logoBytes;
  String? _logoFileName;
  String? _logoError;

  bool _submitting = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _nationalIdController.dispose();
    _phoneController.dispose();
    _referralController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  void _pickLogo() {
    setState(() {
      _logoBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]);
      _logoFileName = 'school_logo.jpg';
      _logoError = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProvince == null || _selectedCity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لطفاً استان و شهر محل خدمت را انتخاب کنید.')),
      );
      return;
    }

    setState(() => _submitting = true);
    final success = await ApiClient.submitSubscriptionRequest(
      applicantName: _fullNameController.text.trim(),
      nationalId: _nationalIdController.text.trim(),
      mobile: _phoneController.text.trim(),
      schoolName: _detailsController.text.trim().isNotEmpty
          ? _detailsController.text.trim()
          : '$_selectedProvince - $_selectedCity',
      kind: 'subscription',
      province: _selectedProvince,
      city: _selectedCity,
      referralCode: _referralController.text.trim().isEmpty ? null : _referralController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'درخواست $_title با موفقیت در سامانه ثبت شد.'
            : 'ثبت درخواست ناموفق بود؛ اتصال و اطلاعات را بررسی و دوباره تلاش کنید.'),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(_title),
          backgroundColor: _accent,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // اطلاعات فردی متقاضی
                TextFormField(
                  controller: _fullNameController,
                  decoration: const InputDecoration(
                    labelText: 'نام و نام خانوادگی متقاضی',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (val) => val == null || val.trim().isEmpty ? 'نام و نام خانوادگی الزامی است.' : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _nationalIdController,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  decoration: const InputDecoration(
                    labelText: 'کد ملی (۱۰ رقم)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.badge),
                    counterText: '',
                  ),
                  validator: (val) {
                    final v = val?.trim() ?? '';
                    if (v.length != 10) return 'کد ملی باید دقیقاً ۱۰ رقم باشد.';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'شماره همراه (موبایل)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone_android),
                  ),
                  validator: (val) {
                    final phone = val?.replaceAll(RegExp(r'[^0-9۰-۹]'), '') ?? '';
                    if (phone.length < 10) return 'شماره همراه معتبر نیست.';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // استان و شهر وابسته
                DropdownButtonFormField<String>(
                  value: _selectedProvince,
                  decoration: const InputDecoration(
                    labelText: 'استان',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_city),
                  ),
                  items: _provinceCities.keys.map((province) {
                    return DropdownMenuItem(value: province, child: Text(province));
                  }).toList(),
                  onChanged: (province) {
                    setState(() {
                      _selectedProvince = province;
                      _selectedCity = null;
                    });
                  },
                ),
                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  value: _selectedCity,
                  decoration: const InputDecoration(
                    labelText: 'شهر',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.map),
                  ),
                  items: _selectedProvince == null
                      ? []
                      : _provinceCities[_selectedProvince!]!.map((city) {
                          return DropdownMenuItem(value: city, child: Text(city));
                        }).toList(),
                  onChanged: (_selectedProvince == null) ? null : (city) => setState(() => _selectedCity = city),
                ),
                const SizedBox(height: 16),

                // کد معرف (اختیاری)
                TextFormField(
                  controller: _referralController,
                  decoration: const InputDecoration(
                    labelText: 'کد معرف (اختیاری)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.card_giftcard),
                  ),
                  validator: (val) {
                    if (val != null && val.trim().isNotEmpty && val.trim().length < 4) {
                      return 'کد معرف نامعتبر است.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // لوگو / آیکون مدرسه
                InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'لوگو یا آیکون مدرسه (JPG/PNG/WEBP، حداکثر ۲ مگابایت)',
                    border: const OutlineInputBorder(),
                    errorText: _logoError,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          _logoFileName ?? 'فایلی انتخاب نشده است',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: _logoFileName != null ? Colors.green[800] : Colors.grey),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _pickLogo,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('انتخاب فایل'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // توضیحات تکمیلی
                TextFormField(
                  controller: _detailsController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'توضیحات تکمیلی اشتراک (اختیاری)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: _accent),
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: const Text('ثبت درخواست اشتراک', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
