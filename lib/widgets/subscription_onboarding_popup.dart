import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_client.dart';

bool isValidIranianNationalId(String input) {
  final clean = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (clean.length != 10) return false;
  if (RegExp(r'^(\d)\1{9}$').hasMatch(clean)) return false;

  var sum = 0;
  for (var i = 0; i < 9; i++) {
    sum += int.parse(clean[i]) * (10 - i);
  }
  final rem = sum % 11;
  final check = int.parse(clean[9]);
  return (rem < 2 && check == rem) || (rem >= 2 && check == (11 - rem));
}

bool isValidIranianMobile(String input) {
  final clean = input.replaceAll(RegExp(r'[^0-9]'), '');
  return RegExp(r'^09\d{9}$').hasMatch(clean);
}

class SubscriptionOnboardingPopup extends StatefulWidget {
  final bool initialIsNewRegistration;

  const SubscriptionOnboardingPopup({
    super.key,
    this.initialIsNewRegistration = true,
  });

  @override
  State<SubscriptionOnboardingPopup> createState() =>
      _SubscriptionOnboardingPopupState();
}

class _SubscriptionOnboardingPopupState
    extends State<SubscriptionOnboardingPopup> {
  final _formKey = GlobalKey<FormState>();

  late bool _isNewRegistration;
  bool _isLoading = false;

  // Controllers
  final _nameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _mobileController = TextEditingController();
  final _referralController = TextEditingController();
  final _schoolNameController = TextEditingController();

  String? _selectedProvince;
  String? _selectedCity;
  String? _selectedPlan;
  XFile? _schoolLogoFile;
  String _selectedSchoolIcon = 'school';

  final Map<String, List<String>> _provinces = {
    'آذربایجان شرقی': ['تبریز', 'مراغه', 'مرند'],
    'آذربایجان غربی': ['آذربایجان غربی'],
    'اردبیل': ['اردبیل'],
    'اصفهان': ['اصفهان', 'کاشان', 'نجف\u200cآباد'],
    'البرز': ['البرز'],
    'ایلام': ['ایلام'],
    'بوشهر': ['بوشهر'],
    'تهران': ['تهران', 'ری', 'شمیرانات', 'اسلامشهر'],
    'چهارمحال و بختیاری': ['چهارمحال و بختیاری'],
    'خراسان جنوبی': ['خراسان جنوبی'],
    'خراسان رضوی': ['مشهد', 'نیشابور', 'سبزوار'],
    'خراسان شمالی': ['خراسان شمالی'],
    'خوزستان': ['خوزستان'],
    'زنجان': ['زنجان'],
    'سمنان': ['سمنان'],
    'سیستان و بلوچستان': ['سیستان و بلوچستان'],
    'فارس': ['شیراز', 'مرودشت', 'جهرم'],
    'قزوین': ['قزوین'],
    'قم': ['قم'],
    'کردستان': ['کردستان'],
    'کرمان': ['کرمان'],
    'کرمانشاه': ['کرمانشاه'],
    'کهگیلویه و بویراحمد': ['کهگیلویه و بویراحمد'],
    'گلستان': ['گلستان'],
    'گیلان': ['گیلان'],
    'لرستان': ['لرستان'],
    'مازندران': ['مازندران'],
    'مرکزی': ['مرکزی'],
    'هرمزگان': ['هرمزگان'],
    'همدان': ['همدان'],
    'یزد': ['یزد'],
  };

  final Map<String, String> _provinceCodes = {
    'آذربایجان شرقی': '01',
    'آذربایجان غربی': '02',
    'اردبیل': '03',
    'اصفهان': '04',
    'البرز': '05',
    'ایلام': '06',
    'بوشهر': '07',
    'تهران': '08',
    'چهارمحال و بختیاری': '09',
    'خراسان جنوبی': '10',
    'خراسان رضوی': '11',
    'خراسان شمالی': '12',
    'خوزستان': '13',
    'زنجان': '14',
    'سمنان': '15',
    'سیستان و بلوچستان': '16',
    'فارس': '17',
    'قزوین': '18',
    'قم': '19',
    'کردستان': '20',
    'کرمان': '21',
    'کرمانشاه': '22',
    'کهگیلویه و بویراحمد': '23',
    'گلستان': '24',
    'گیلان': '25',
    'لرستان': '26',
    'مازندران': '27',
    'مرکزی': '28',
    'هرمزگان': '29',
    'همدان': '30',
    'یزد': '31',
  };

  final List<Map<String, dynamic>> _plans = [
    {'id': 'eco', 'title': 'اشتراک اقتصادی (Eco)', 'price': '۵۰۰,۰۰۰ تومان', 'duration': '۳ ماهه'},
    {'id': 'plus', 'title': 'اشتراک پلاس (Plus)', 'price': '۱,۲۰۰,۰۰۰ تومان', 'duration': '۶ ماهه'},
    {'id': 'pro', 'title': 'اشتراک حرفه‌ای (Pro)', 'price': '۲,۰۰۰,۰۰۰ تومان', 'duration': '۱ ساله'},
    {'id': 'promax', 'title': 'اشتراک سازمانی (Pro Max)', 'price': '۳,۵۰۰,۰۰۰ تومان', 'duration': '۱ ساله اختصاصی'},
  ];

  final List<Map<String, dynamic>> _schoolIcons = [
    {'code': 'school', 'label': 'مدرسه', 'icon': Icons.school},
    {'code': 'menu_book', 'label': 'کتاب', 'icon': Icons.menu_book},
    {'code': 'workspace_premium', 'label': 'ستاره / رتبه', 'icon': Icons.workspace_premium},
    {'code': 'public', 'label': 'جهانی', 'icon': Icons.public},
    {'code': 'military_tech', 'label': 'نشان افتخار', 'icon': Icons.military_tech},
  ];

  @override
  void initState() {
    super.initState();
    _isNewRegistration = widget.initialIsNewRegistration;
    _selectedPlan = _plans.first['id'];
    _loadInitialDataIfRenewal();
  }

  void _loadInitialDataIfRenewal() {
    if (!_isNewRegistration) {
      _nameController.text = 'مدیر محترم آموزشگاه';
      _schoolNameController.text = 'دبیرستان نمونه هاتف';
      _selectedProvince = 'تهران';
      _selectedCity = 'تهران';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nationalIdController.dispose();
    _mobileController.dispose();
    _referralController.dispose();
    _schoolNameController.dispose();
    super.dispose();
  }

  Future<void> _pickSchoolLogo() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _schoolLogoFile = picked;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در انتخاب تصویر لوگو: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSchoolIconPicker() {
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'انتخاب آیکون اختصاصی مدرسه',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  alignment: WrapAlignment.center,
                  children: _schoolIcons.map((item) {
                    final isSelected = item['code'] == _selectedSchoolIcon;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedSchoolIcon = item['code'] as String;
                        });
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 90,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFF97316).withOpacity(0.12)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFFF97316)
                                : Colors.grey.shade200,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              item['icon'] as IconData,
                              size: 32,
                              color: isSelected
                                  ? const Color(0xFFF97316)
                                  : Colors.grey.shade700,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item['label'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? const Color(0xFFF97316)
                                    : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _schoolLogoPreview() {
    if (_schoolLogoFile != null) {
      if (kIsWeb) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            _schoolLogoFile!.path,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
          ),
        );
      } else {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(_schoolLogoFile!.path),
            width: 60,
            height: 60,
            fit: BoxFit.cover,
          ),
        );
      }
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        'assets/images/photo_1792589527432.webp',
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (ctx, _, __) => Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: const Color(0xFFF97316).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.school, color: Color(0xFFF97316), size: 30),
        ),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProvince == null || _selectedCity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لطفاً استان و شهر را انتخاب کنید'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFF97316)),
      ),
    );

    try {
      final pCode = _provinceCodes[_selectedProvince] ?? '01';
      final generated8DigitSchoolCode = '$pCode${DateTime.now().millisecondsSinceEpoch.toString().substring(7, 13)}';

      final Map<String, String> payload = {
        'is_new_registration': _isNewRegistration.toString(),
        'full_name': _nameController.text.trim(),
        'national_id': _nationalIdController.text.trim(),
        'mobile': _mobileController.text.trim(),
        'province': _selectedProvince!,
        'city': _selectedCity!,
        'referral_code': _referralController.text.trim(),
        'plan_id': _selectedPlan ?? 'eco',
        'school_name': _schoolNameController.text.trim(),
        'school_code': generated8DigitSchoolCode,
        'school_icon': _selectedSchoolIcon,
      };

      if (_schoolLogoFile != null) {
        await ApiClient.instance.uploadMultipart(
          '/api/tenants/register-subscription/',
          fields: payload,
          file: _schoolLogoFile!,
          fileFieldKey: 'logo',
        );
      } else {
        await ApiClient.instance.post('/api/tenants/register-subscription/', payload);
      }

      if (mounted) Navigator.pop(context); // Close dialog

      if (mounted) {
        Navigator.pop(context, {
          ...payload,
          'school_code': generated8DigitSchoolCode,
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isNewRegistration
                  ? 'ثبت‌نام با موفقیت انجام شد! کد ۸ رقمی مدرسه: $generated8DigitSchoolCode (پیامک تایید ارسال شد)'
                  : 'اشتراک با موفقیت تمدید شد و کدهای سازمانی فعال گردیدند.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close dialog
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در پردازش ثبت‌نام یا درگاه پرداخت: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFFF97316)),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFF97316), width: 1.5),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFFF97316)),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab(String label, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF97316) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey.shade700,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'به مجموعه بزرگ هاتف خوش آمدید',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFFF97316),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'فرم یکپارچه اشتراک سازمانی، تعرفه‌ها و صدور شناسه',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 14),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _tab('ثبت‌نام جدید', _isNewRegistration, () {
                    setState(() {
                      _isNewRegistration = true;
                      _formKey.currentState?.reset();
                    });
                  }),
                  _tab('تمدید اشتراک', !_isNewRegistration, () {
                    setState(() {
                      _isNewRegistration = false;
                      _loadInitialDataIfRenewal();
                    });
                  }),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // بخش اول: مشخصات متقاضی
                      _sectionTitle('بخش اول: مشخصات هویتی و ارتباطی', Icons.person_outline),
                      TextFormField(
                        controller: _nameController,
                        decoration: _decoration('نام و نام خانوادگی', Icons.person),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'نام و نام خانوادگی الزامی است';
                          if (v.trim().split(RegExp(r'\s+')).length < 2) {
                            return 'لطفاً نام و نام خانوادگی را کامل وارد کنید';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nationalIdController,
                        keyboardType: TextInputType.number,
                        maxLength: 10,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: _decoration('کد ملی (۱۰ رقم)', Icons.badge).copyWith(counterText: ''),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'کد ملی الزامی است';
                          if (v.trim().length != 10) return 'کد ملی باید دقیقاً ۱۰ رقم باشد';
                          if (!isValidIranianNationalId(v)) return 'کد ملی وارد شده طبق الگوریتم معتبر نیست';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _mobileController,
                        keyboardType: TextInputType.phone,
                        maxLength: 11,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: _decoration('شماره همراه (۰۹...)', Icons.phone_android).copyWith(counterText: ''),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'شماره همراه الزامی است';
                          if (!isValidIranianMobile(v)) return 'شماره همراه نامعتبر است (مثال: 09121234567)';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedProvince,
                              decoration: _decoration('استان', Icons.location_on),
                              items: _provinces.keys.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                              onChanged: (val) {
                                setState(() {
                                  _selectedProvince = val;
                                  _selectedCity = null;
                                });
                              },
                              validator: (v) => v == null ? 'انتخاب استان الزامی است' : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: _selectedCity,
                              decoration: _decoration('شهر', Icons.location_city),
                              items: (_selectedProvince != null ? _provinces[_selectedProvince]! : <String>[])
                                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                                  .toList(),
                              onChanged: (val) => setState(() => _selectedCity = val),
                              validator: (v) => v == null ? 'انتخاب شهر الزامی است' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _referralController,
                        decoration: _decoration('کد معرف (اختیاری)', Icons.card_giftcard),
                      ),

                      // بخش دوم: تعرفه‌های پویا
                      _sectionTitle('بخش دوم: انتخاب تعرفه اشتراک', Icons.monetization_on_outlined),
                      DropdownButtonFormField<String>(
                        value: _selectedPlan,
                        decoration: _decoration('طرح اشتراک', Icons.card_membership),
                        items: _plans.map((p) {
                          return DropdownMenuItem<String>(
                            value: p['id'] as String,
                            child: Text('${p['title']} - ${p['price']}'),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => _selectedPlan = v),
                      ),

                      // بخش سوم: سفارشی‌سازی مدرسه
                      _sectionTitle('بخش سوم: اطلاعات و نشان سازمانی مدرسه', Icons.account_balance_outlined),
                      TextFormField(
                        controller: _schoolNameController,
                        decoration: _decoration('نام رسمی مدرسه', Icons.domain),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'لطفاً نام مدرسه را وارد کنید' : null,
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _schoolLogoPreview(),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _schoolLogoFile != null ? 'لوگوی اختصاصی انتخاب شده' : 'لوگوی پیش‌فرض هاتف فعال است',
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _schoolLogoFile != null ? _schoolLogoFile!.name : 'در صورت عدم انتخاب، نماد استاندارد سامانه اعمال خواهد شد.',
                                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _pickSchoolLogo,
                                  icon: const Icon(Icons.upload_file, size: 18),
                                  label: Text(_schoolLogoFile != null ? 'تغییر' : 'انتخاب لوگو'),
                                  style: TextButton.styleFrom(foregroundColor: const Color(0xFFF97316)),
                                ),
                              ],
                            ),
                            if (_schoolLogoFile != null)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: () => setState(() => _schoolLogoFile = null),
                                  style: TextButton.styleFrom(foregroundColor: Colors.red, padding: EdgeInsets.zero),
                                  child: const Text('حذف لوگو و استفاده از پیش‌فرض', style: TextStyle(fontSize: 11)),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _showSchoolIconPicker,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    _schoolIcons.firstWhere((e) => e['code'] == _selectedSchoolIcon)['icon'] as IconData,
                                    color: const Color(0xFFF97316),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'آیکون اختصاصی: ${_schoolIcons.firstWhere((e) => e['code'] == _selectedSchoolIcon)['label']}',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                              const Icon(Icons.keyboard_arrow_left, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),

                      // بخش چهارم: پرداخت، پیامک و صدور کدها
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _submitForm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF97316),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            _isNewRegistration
                                ? 'اتصال به درگاه و صدور کد ۸ رقمی مدرسه'
                                : 'تایید پرداخت و تمدید اشتراک سازمانی',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
