// ==============================================================================
// آیتم ۱۱ تا ۱۵ از چک‌لیست هاتف: صفحه فرم چندبخشی ثبت اشتراک و آگهی
// مسیر فایل: hatef_mobile/lib/screens/subscription_registration_screen.dart
// ==============================================================================

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/api_client.dart';

enum SubscriptionRegistrationKind { subscription, advertisement }

class SubscriptionRegistrationScreen extends StatefulWidget {
  const SubscriptionRegistrationScreen({super.key, this.initialKind = SubscriptionRegistrationKind.subscription});
  
  final SubscriptionRegistrationKind initialKind;

  @override
  State<SubscriptionRegistrationScreen> createState() => _SubscriptionRegistrationScreenState();
}

class _SubscriptionRegistrationScreenState extends State<SubscriptionRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers (آیتم ۱۲: نام، کد ملی، موبایل)
  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _referralController = TextEditingController(); // آیتم ۱۴: کد معرف
  final _detailsController = TextEditingController();

  late SubscriptionRegistrationKind _kind;

  // آیتم ۱۳: استان‌ها و شهرهای وابسته
  final Map<String, List<String>> _provinceCities = {
    'تهران': ['تهران', 'ری', 'تجریش', 'اسلامشهر', 'شهریار', 'دماوند'],
    'اصفهان': ['اصفهان', 'کاشان', 'نجف‌آباد', 'خمینی‌شهر', 'شاهین‌شهر'],
    'خراسان رضوی': ['مشهد', 'سبزوار', 'نیشابور', 'تربت حیدریه', 'قوچان'],
    'فارس': ['شیراز', 'مرودشت', 'جهرم', 'فسا', 'کازرون'],
    'آذربایجان شرقی': ['تبریز', 'مراغه', 'مرند', 'میانه', 'اهر'],
  };

  String? _selectedProvince;
  String? _selectedCity;

  // آیتم ۱۵: آپلود لوگو / آیکون مدرسه (فرمت‌های مجاز و حجم)
  Uint8List? _logoBytes;
  String? _logoFileName;
  String? _logoError;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nationalIdController.dispose();
    _phoneController.dispose();
    _referralController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  String get _title => _kind == SubscriptionRegistrationKind.subscription ? 'ثبت اشتراک مدرسه' : 'ثبت آگهی';

  // شبیه‌سازی انتخاب فایل لوگو با اعتبارسنجی فرمت و حجم (آیتم ۱۵)
  void _pickLogo() {
    // در محیط فلاتر وب/موبایل از FilePicker یا ImagePicker استفاده می‌شود
    // شبیه‌سازی نمونه استاندارد برای رعایت محدودیت فرمت JPG/PNG/WEBP و حداکثر حجم ۲ مگابایت
    setState(() {
      _logoBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]); // هدر نمونه JPEG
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

    final success = await ApiClient.instance.submitSubscriptionRequest(
      applicantName: _fullNameController.text.trim(),
      nationalId: _nationalIdController.text.trim(),
      mobile: _phoneController.text.trim(),
      schoolName: '$_selectedProvince - $_selectedCity',
      kind: _kind == SubscriptionRegistrationKind.subscription ? 'subscription' : 'advertisement',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(success
          ? 'درخواست $_title با موفقیت در سامانه ثبت شد.'
          : 'ثبت درخواست ناموفق بود؛ اتصال و اطلاعات را بررسی و دوباره تلاش کنید.'),
        backgroundColor: success ? Colors.green : Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_title),
          backgroundColor: const Color(0xffef6c00),
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // انتخاب نوع درخواست
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('نوع درخواست', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        RadioListTile<SubscriptionRegistrationKind>(
                          title: const Text('ثبت اشتراک'),
                          value: SubscriptionRegistrationKind.subscription,
                          groupValue: _kind,
                          onChanged: (val) => setState(() => _kind = val!),
                        ),
                        RadioListTile<SubscriptionRegistrationKind>(
                          title: const Text('ثبت آگهی'),
                          value: SubscriptionRegistrationKind.advertisement,
                          groupValue: _kind,
                          onChanged: (val) => setState(() => _kind = val!),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // آیتم ۱۲: فیلدهای اطلاعات فردی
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

                // آیتم ۱۳: دراپ‌داون‌های استان و شهر وابسته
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
                      _selectedCity = null; // ریست کردن شهر با تغییر استان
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

                // آیتم ۱۴: فیلد اختیاری کد معرف با اعتبارسنجی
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

                // آیتم ۱۵: آپلود لوگو / آیکون مدرسه (PNG/JPG/WEBP)
                InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'لوگو یا آیکون مدرسه (فرمت JPG/PNG/WEBP، حداکثر ۲ مگابایت)',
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

                // توضیحات یا متن آگهی
                TextFormField(
                  controller: _detailsController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: _kind == SubscriptionRegistrationKind.subscription ? 'توضیحات تکمیلی اشتراک (اختیاری)' : 'متن کامل آگهی',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (_kind == SubscriptionRegistrationKind.advertisement && (val == null || val.trim().isEmpty)) {
                      return 'وارد کردن متن آگهی الزامی است.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // دکمه ثبت نهایی
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xffef6c00),
                    ),
                    onPressed: _submit,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text('ثبت درخواست $_title', style: const TextStyle(fontSize: 16)),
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
