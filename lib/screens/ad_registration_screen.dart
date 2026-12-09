// ==============================================================================
// صفحه «ثبت آگهی» — جریان سه‌مرحله‌ای (اطلاعات پایه ← جزئیات و تاریخ نشر ← پیش‌فاکتور)
// مسیر فایل: hatef_mobile/lib/screens/ad_registration_screen.dart
// ==============================================================================

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../services/api_client.dart';

class AdRegistrationScreen extends StatefulWidget {
  const AdRegistrationScreen({super.key});

  @override
  State<AdRegistrationScreen> createState() => _AdRegistrationScreenState();
}

class _AdRegistrationScreenState extends State<AdRegistrationScreen> {
  static const Color _accent = Color(0xFFEF6C00);

  int _step = 1;
  bool _submitting = false;

  // مرحله ۱
  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _mobileController = TextEditingController();
  final _brandNameController = TextEditingController();

  // مرحله ۲
  final _adTitleController = TextEditingController();
  String _scope = 'ملی';
  String _placement = 'صفحه اول';
  Jalali _publishDate = Jalali.now();

  static const List<String> _scopes = ['ملی', 'استانی', 'شهر'];
  static const List<String> _placements = ['صفحه اول', 'صفحه دوم', 'بنر ویژه هدر'];

  @override
  void dispose() {
    _fullNameController.dispose();
    _nationalIdController.dispose();
    _mobileController.dispose();
    _brandNameController.dispose();
    _adTitleController.dispose();
    super.dispose();
  }

  String get _dateLabel {
    final f = _publishDate.formatter;
    return '${f.yyyy}/${f.mm}/${f.dd}';
  }

  void _toast(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _publishDate.toDateTime(),
      firstDate: Jalali(1400, 1, 1).toDateTime(),
      lastDate: Jalali(1410, 12, 29).toDateTime(),
    );
    if (picked != null) {
      setState(() => _publishDate = Jalali.fromDateTime(picked));
    }
  }

  void _nextFromStepOne() {
    if (_fullNameController.text.trim().isEmpty ||
        _nationalIdController.text.trim().length != 10 ||
        _mobileController.text.trim().isEmpty ||
        _brandNameController.text.trim().isEmpty) {
      _toast('نام، کد ملی ۱۰ رقمی، موبایل و نام برند الزامی است.', error: true);
      return;
    }
    setState(() => _step = 2);
  }

  void _nextFromStepTwo() {
    if (_adTitleController.text.trim().isEmpty) {
      _toast('عنوان آگهی الزامی است.', error: true);
      return;
    }
    setState(() => _step = 3);
  }

  Future<void> _confirmAndSubmit() async {
    setState(() => _submitting = true);
    final ok = await ApiClient.submitSubscriptionRequest(
      applicantName: _fullNameController.text.trim(),
      nationalId: _nationalIdController.text.trim(),
      mobile: _mobileController.text.trim(),
      schoolName: _brandNameController.text.trim(),
      kind: 'advertisement',
      description: 'عنوان: ${_adTitleController.text.trim()} | محدوده: $_scope | '
          'جایگاه: $_placement | تاریخ نشر: $_dateLabel',
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      _toast('آگهی ثبت شد؛ پیش‌فاکتور برای پیگیری ارسال می‌شود.');
      Navigator.of(context).maybePop();
    } else {
      _toast('ثبت آگهی ناموفق بود؛ اتصال و اطلاعات را بررسی کنید.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ثبت آگهی'),
          backgroundColor: _accent,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Column(
            children: [
              _buildStepHeader(),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: _step == 1
                      ? _buildStepOne()
                      : _step == 2
                          ? _buildStepTwo()
                          : _buildStepThree(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepHeader() {
    const titles = ['اطلاعات پایه', 'جزئیات آگهی', 'پیش‌فاکتور'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Row(
        children: List.generate(3, (i) {
          final n = i + 1;
          final active = _step >= n;
          return Expanded(
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? _accent : Colors.grey.shade300,
                  ),
                  child: Text(
                    '$n',
                    style: TextStyle(
                      color: active ? Colors.white : Colors.grey.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  titles[i],
                  style: TextStyle(
                    fontSize: 12,
                    color: active ? _accent : Colors.grey,
                    fontWeight: active ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('مرحله ۱ از ۳ — اطلاعات پایه', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        TextField(
          controller: _fullNameController,
          decoration: const InputDecoration(
            labelText: 'نام و نام خانوادگی',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.person),
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: _nationalIdController,
          keyboardType: TextInputType.number,
          maxLength: 10,
          decoration: const InputDecoration(
            labelText: 'کد ملی (۱۰ رقم)',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.badge),
            counterText: '',
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: _mobileController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'شماره موبایل',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.phone_android),
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: _brandNameController,
          decoration: const InputDecoration(
            labelText: 'نام برند کسب‌وکار',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.storefront),
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white),
            onPressed: _nextFromStepOne,
            child: const Text('بعدی', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }

  Widget _buildStepTwo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('مرحله ۲ از ۳ — جزئیات و تاریخ نشر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        TextField(
          controller: _adTitleController,
          decoration: const InputDecoration(
            labelText: 'عنوان آگهی',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.campaign),
          ),
        ),
        const SizedBox(height: 15),
        DropdownButtonFormField<String>(
          value: _scope,
          decoration: const InputDecoration(labelText: 'محدوده نمایش', border: OutlineInputBorder()),
          items: _scopes.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _scope = v ?? _scope),
        ),
        const SizedBox(height: 15),
        DropdownButtonFormField<String>(
          value: _placement,
          decoration: const InputDecoration(labelText: 'جایگاه نشر', border: OutlineInputBorder()),
          items: _placements.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
          onChanged: (v) => setState(() => _placement = v ?? _placement),
        ),
        const SizedBox(height: 15),
        InputDecorator(
          decoration: const InputDecoration(labelText: 'تاریخ نشر (شمسی)', border: OutlineInputBorder()),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_dateLabel, style: const TextStyle(fontWeight: FontWeight.bold)),
              TextButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month),
                label: const Text('انتخاب تاریخ'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () => setState(() => _step = 1),
                  child: const Text('بازگشت'),
                ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white),
                  onPressed: _nextFromStepTwo,
                  child: const Text('تایید و پیش‌فاکتور'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStepThree() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('مرحله ۳ از ۳ — پیش‌فاکتور نهایی', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('نام کامل: ${_fullNameController.text.trim()}'),
                Text('کد ملی: ${_nationalIdController.text.trim()}'),
                Text('شماره موبایل: ${_mobileController.text.trim()}'),
                Text('برند کسب‌وکار: ${_brandNameController.text.trim()}'),
                const Divider(),
                Text('عنوان آگهی: ${_adTitleController.text.trim()}'),
                Text('محدوده نمایش: $_scope'),
                Text('جایگاه نشر: $_placement'),
                Text('تاریخ نشر (شمسی): $_dateLabel'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        if (_submitting)
          const Center(child: CircularProgressIndicator())
        else
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _step = 2),
                    child: const Text('ویرایش'),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                    onPressed: _confirmAndSubmit,
                    child: const Text('تایید و ثبت نهایی'),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
