import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ApplicantInfoFormWidget extends StatelessWidget {
  final TextEditingController fullNameController;
  final TextEditingController mobileController;
  final TextEditingController nationalIdController;
  final bool enabled;

  const ApplicantInfoFormWidget({
    Key? key,
    required this.fullNameController,
    required this.mobileController,
    required this.nationalIdController,
    this.enabled = true,
  }) : super(key: key);

  /// اعتبارسنجی دقیق الگوریتم شماره ملی ایران (بدون شبیه‌سازی)
  static bool isValidIranianNationalId(String input) {
    if (input.length != 10 || !RegExp(r'^\d{10}$').hasMatch(input)) {
      return false;
    }
    // جلوگیری از ارقام کاملاً یکسان مانند 0000000000 یا 1111111111
    if (RegExp(r'^(\d)\1{9}$').hasMatch(input)) {
      return false;
    }

    int check = int.parse(input[9]);
    int sum = 0;
    for (int i = 0; i < 9; i++) {
      sum += int.parse(input[i]) * (10 - i);
    }
    int remainder = sum % 11;
    return (remainder < 2 && check == remainder) ||
        (remainder >= 2 && check == (11 - remainder));
  }

  /// اعتبارسنجی شماره همراه معتبر ایران (۰۹xxxxxxxx)
  static bool isValidIranianMobile(String input) {
    return RegExp(r'^09\d{9}$').hasMatch(input);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'مشخصات متقاضی',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        // فیلد نام و نام خانوادگی
        TextFormField(
          controller: fullNameController,
          enabled: enabled,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'نام و نام خانوادگی',
            prefixIcon: Icon(Icons.person_outline),
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'لطفاً نام و نام خانوادگی را وارد کنید';
            }
            if (value.trim().split(' ').length < 2) {
              return 'لطفاً نام و نام خانوادگی را کامل وارد نمایید';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        // فیلد شماره موبایل
        TextFormField(
          controller: mobileController,
          enabled: enabled,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          maxLength: 11,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'شماره تلفن همراه',
            hintText: '۰۹xxxxxxxxx',
            prefixIcon: Icon(Icons.phone_android_outlined),
            border: OutlineInputBorder(),
            counterText: '',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'شماره موبایل الزامی است';
            }
            if (!isValidIranianMobile(value)) {
              return 'شماره موبایل وارد شده نامعتبر است (مثال: ۰۹۱۲۳۴۵۶۷۸۹)';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        // فیلد کد ملی
        TextFormField(
          controller: nationalIdController,
          enabled: enabled,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          maxLength: 10,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'کد ملی (۱۰ رقم)',
            prefixIcon: Icon(Icons.badge_outlined),
            border: OutlineInputBorder(),
            counterText: '',
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'کد ملی الزامی است';
            }
            if (!isValidIranianNationalId(value)) {
              return 'کد ملی وارد شده طبق الگوریتم ثبت احوال معتبر نیست';
            }
            return null;
          },
        ),
      ],
    );
  }
}
