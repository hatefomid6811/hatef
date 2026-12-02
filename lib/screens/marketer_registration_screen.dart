import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_client.dart';

class MarketerRegistrationScreen extends StatefulWidget {
  const MarketerRegistrationScreen({super.key});

  @override
  State<MarketerRegistrationScreen> createState() =>
      _MarketerRegistrationScreenState();
}

class _MarketerRegistrationScreenState
    extends State<MarketerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _shebaController = TextEditingController();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _mobileController.dispose();
    _nationalIdController.dispose();
    _shebaController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      await ApiClient.instance.post(
        '/api/v1/marketers/register/',
        {
          'full_name': _fullNameController.text.trim(),
          'mobile': _mobileController.text.trim(),
          'national_id': _nationalIdController.text.trim(),
          'sheba': _shebaController.text.trim(),
        },
        auth: false,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Color(0xFF15803D), size: 28),
              SizedBox(width: 8),
              Text('ثبت‌نام موفق', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            'درخواست همکاری شما با موفقیت ثبت شد.\nکد معرف اختصاصی شما به شماره همراه ارسال خواهد شد.',
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, height: 1.6),
            textDirection: TextDirection.rtl,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
              child: const Text('متوجه شدم', style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت اطلاعات: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: const Text(
            'همکاری با سامانه هاتف',
            style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold, fontSize: 18),
          ),
          backgroundColor: const Color(0xFF0D9488),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCCFBF1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF14B8A6)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.handshake_rounded, color: Color(0xFF0F766E), size: 32),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'با ثبت‌نام به عنوان همکار و معرفی مدارس به سامانه هاتف، از کمیسیون دوره‌ای بهره‌مند شوید.',
                          style: TextStyle(fontFamily: 'Vazirmatn', color: Color(0xFF0F766E), fontSize: 13, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _fullNameController,
                  decoration: InputDecoration(
                    labelText: 'نام و نام خانوادگی',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'نام و نام خانوادگی الزامی است' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11)],
                  decoration: InputDecoration(
                    labelText: 'شماره همراه (جهت دریافت کد تایید)',
                    prefixIcon: const Icon(Icons.phone_android_rounded),
                    hintText: '۰۹۱۲۳۴۵۶۷۸۹',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'شماره همراه الزامی است';
                    if (v.trim().length != 11 || !v.trim().startsWith('09')) return 'شماره همراه نامعتبر است';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nationalIdController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                  decoration: InputDecoration(
                    labelText: 'کد ملی',
                    prefixIcon: const Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'کد ملی الزامی است';
                    if (v.trim().length != 10) return 'کد ملی باید ۱۰ رقم باشد';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _shebaController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(24)],
                  decoration: InputDecoration(
                    labelText: 'شماره شبا (بدون IR جهت تسویه حساب)',
                    prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                    prefixText: 'IR ',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (v) {
                    if (v != null && v.trim().isNotEmpty && v.trim().length != 24) {
                      return 'شماره شبا باید ۲۴ رقم باشد';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D9488),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 2,
                    ),
                    onPressed: _isSubmitting ? null : _submitForm,
                    child: _isSubmitting
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Text('ثبت اطلاعات و دریافت کد معرفی', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 16, fontWeight: FontWeight.bold)),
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
