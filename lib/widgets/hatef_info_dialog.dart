import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../modules/support/support_screen.dart';
import 'hatef_popup.dart';
import 'shell_router.dart';

/// پنجرهٔ شناور «هاتف؛ پل میان مدرسه و خانه» — طرح روشن پاستیلی.
class HatefInfoDialog extends StatefulWidget {
  const HatefInfoDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showHatefPopup<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const HatefInfoDialog(),
    );
  }

  @override
  State<HatefInfoDialog> createState() => _HatefInfoDialogState();
}

class _HatefInfoDialogState extends State<HatefInfoDialog> {
  static const String _defaultOwnerText =
      'مالک و صاحب امتیاز اپلیکیشن هاتف شرکت سهامی خاص دکان گستر من با شماره ثبت ۲۵۸۴۶ با شناسه ملی ۱۴۰۱۴۰۵۱۲۴۹';
  static const String _defaultPhone = '02128425953';
  static const String _prefOwnerKey = 'hatef_owner_text_v1';
  static const String _prefPhoneKey = 'hatef_phone_number_v1';
  static const String _prefLogoKey = 'hatef_license_logo_path_v1';

  static const Color _navy = Color(0xFF17325C);
  static const Color _cream = Color(0xFFFFF9EC);
  static const Color _gold = Color(0xFFE3C27A);
  static const Color _goldSoft = Color(0xFFFBE7B4);
  static const Color _goldHead = Color(0xFFF8D97E);
  static const Color _purple = Color(0xFF9B51C9);
  static const Color _purpleSoft = Color(0xFFEEDFF8);
  static const Color _blue = Color(0xFF2E7BD6);
  static const Color _blueSoft = Color(0xFFDCEAFB);

  String _ownerText = _defaultOwnerText;
  String _phoneNumber = _defaultPhone;
  String? _customLogoPath;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _ownerText = prefs.getString(_prefOwnerKey) ?? _defaultOwnerText;
        _phoneNumber = prefs.getString(_prefPhoneKey) ?? _defaultPhone;
        _customLogoPath = prefs.getString(_prefLogoKey);
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _normalizeDigits(String input) {
    const pers = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    String result = input;
    for (int i = 0; i < 10; i++) {
      result = result
          .replaceAll(pers[i], i.toString())
          .replaceAll(ar[i], i.toString());
    }
    return result;
  }

  Future<void> _saveOwnerText(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefOwnerKey, value);
    if (!mounted) return;
    setState(() => _ownerText = value);
  }

  Future<void> _savePhoneNumber(String value) async {
    final normalized = _normalizeDigits(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefPhoneKey, normalized);
    if (!mounted) return;
    setState(() => _phoneNumber = normalized);
  }

  Future<void> _pickAndSaveLogo() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefLogoKey, picked.path);
      if (!mounted) return;
      setState(() => _customLogoPath = picked.path);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لوگوی مجوز با موفقیت به‌روزرسانی شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در انتخاب تصویر: $e')),
      );
    }
  }

  Future<void> _editOwner() async {
    final controller = TextEditingController(text: _ownerText);
    final result = await showHatefPopup<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ویرایش اطلاعات مالکیت'),
          content: TextField(
            controller: controller,
            maxLines: 5,
            textDirection: TextDirection.rtl,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('انصراف'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (result != null && result.length >= 4) await _saveOwnerText(result);
  }

  Future<void> _editPhone() async {
    final controller = TextEditingController(text: _phoneNumber);
    final result = await showHatefPopup<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ویرایش شمارهٔ تماس'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('انصراف'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (result != null && result.length >= 4) await _savePhoneNumber(result);
  }

  Future<void> _callPhone() async {
    final uri = Uri(scheme: 'tel', path: _phoneNumber);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  void _openSupport() {
    Navigator.of(context).pop();
    ShellRouter.push(context, const SupportScreen());
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 460,
            maxHeight: media.size.height * 0.88,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: _cream,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: _gold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _header(),
                  Flexible(
                    child: _loading
                        ? const Padding(
                            padding: EdgeInsets.all(40),
                            child: CircularProgressIndicator(color: _gold),
                          )
                        : SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                            child: Column(
                              children: [
                                _ownerCard(),
                                const SizedBox(height: 12),
                                _licenseCard(),
                                const SizedBox(height: 12),
                                _contactCard(),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_goldHead, _goldSoft],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: _navy, size: 22),
            splashRadius: 20,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const Expanded(
            child: Text(
              'هاتف؛ پل میان مدرسه و خانه',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _card({
    required String title,
    required Color accent,
    required Color headBg,
    required IconData actionIcon,
    required VoidCallback onAction,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.75), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
            decoration: BoxDecoration(
              color: headBg,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: accent,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      height: 1.6,
                    ),
                  ),
                ),
                InkWell(
                  onTap: onAction,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(actionIcon, color: accent, size: 18),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _ownerCard() {
    return _card(
      title: 'اطلاعات مالکیت',
      accent: const Color(0xFFB8860B),
      headBg: _goldSoft,
      actionIcon: Icons.edit,
      onAction: _editOwner,
      child: Text(
        _ownerText,
        style: const TextStyle(color: _navy, fontSize: 13, height: 1.9),
      ),
    );
  }

  Widget _licenseCard() {
    return _card(
      title: 'مجوزها و نمادها',
      accent: _purple,
      headBg: _purpleSoft,
      actionIcon: Icons.add_photo_alternate,
      onAction: _pickAndSaveLogo,
      child: InkWell(
        onTap: _pickAndSaveLogo,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 108,
          decoration: BoxDecoration(
            color: _cream,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _purple.withOpacity(0.45)),
          ),
          child: Center(
            child: _customLogoPath != null
                ? Padding(
                    padding: const EdgeInsets.all(6),
                    child: Image.file(File(_customLogoPath!), fit: BoxFit.contain),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.verified, color: _purple, size: 30),
                      SizedBox(height: 6),
                      Text(
                        'بارگذاری اینماد / مجوز\n(کلیک کنید)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _navy,
                          fontSize: 12,
                          height: 1.7,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _contactCard() {
    return _card(
      title: 'ارتباط با ما',
      accent: _blue,
      headBg: _blueSoft,
      actionIcon: Icons.edit,
      onAction: _editPhone,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: _callPhone,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _blue.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.phone, color: _blue, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _phoneNumber,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _openSupport,
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text(
                'پشتیبانی / چت',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
