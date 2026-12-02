import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_client.dart';
import '../services/banner_service.dart';
import '../widgets/banner_slider.dart';
import '../widgets/ticker.dart';
import '../modules/support/support_screen.dart';

class HatefAboutScreen extends StatefulWidget {
  const HatefAboutScreen({Key? key}) : super(key: key);

  @override
  State<HatefAboutScreen> createState() => _HatefAboutScreenState();
}

class _HatefAboutScreenState extends State<HatefAboutScreen> {
  static const String _defaultOwnerText =
      'مالک و صاحب امتیاز اپلیکیشن هاتف شرکت سهامی خاص دکان گستر من با شماره ثبت ۲۵۸۴۶ با شناسه ملی ۱۴۰۱۴۰۵۱۲۴۹';
  static const String _defaultPhone = '02128425953';
  static const String _prefOwnerKey = 'hatef_owner_text_v1';
  static const String _prefPhoneKey = 'hatef_phone_number_v1';
  static const String _prefLogoKey = 'hatef_license_logo_path_v1';

  String _ownerText = _defaultOwnerText;
  String _phoneNumber = _defaultPhone;
  String? _customLogoPath;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStoredData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showHatefInfoDialog(context);
    });
  }

  Future<void> _loadStoredData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _ownerText = prefs.getString(_prefOwnerKey) ?? _defaultOwnerText;
        _phoneNumber = prefs.getString(_prefPhoneKey) ?? _defaultPhone;
        _customLogoPath = prefs.getString(_prefLogoKey);
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveOwnerText(String newText) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefOwnerKey, newText);
    setState(() {
      _ownerText = newText;
    });
  }

  Future<void> _savePhoneNumber(String newPhone) async {
    final normalized = _normalizeDigits(newPhone);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefPhoneKey, normalized);
    setState(() {
      _phoneNumber = normalized;
    });
  }

  Future<void> _pickAndSaveLogo() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefLogoKey, pickedFile.path);
        setState(() {
          _customLogoPath = pickedFile.path;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لوگوی مجوز با موفقیت به‌روزرسانی شد')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در انتخاب تصویر: $e')),
      );
    }
  }

  String _normalizeDigits(String input) {
    const pers = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const ar = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    String result = input;
    for (int i = 0; i < 10; i++) {
      result = result.replaceAll(pers[i], i.toString()).replaceAll(ar[i], i.toString());
    }
    return result;
  }

  void _showEditOwnerDialog() {
    final controller = TextEditingController(text: _ownerText);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D24),
        title: const Text('ویرایش متن مالکیت', style: TextStyle(color: Colors.amber)),
        content: TextField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.amber)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                _saveOwnerText(controller.text.trim());
                Navigator.pop(context);
              }
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }

  void _showEditPhoneDialog() {
    final controller = TextEditingController(text: _phoneNumber);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1D24),
        title: const Text('ویرایش شماره تماس', style: TextStyle(color: Colors.blueAccent)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'مثال: 02128425953',
            hintStyle: TextStyle(color: Colors.white54),
            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blueAccent)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, foregroundColor: Colors.white),
            onPressed: () {
              if (controller.text.trim().length >= 4) {
                _savePhoneNumber(controller.text.trim());
                Navigator.pop(context);
              }
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }

  void _showHatefInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 700, maxHeight: 600),
            decoration: BoxDecoration(
              color: const Color(0xFF111318),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amber.withOpacity(0.5), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.8),
                  blurRadius: 20,
                  spreadRadius: 5,
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // هدر دیالوگ
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(width: 24),
                      Text(
                        'هاتف؛ پل میان مدرسه و خانه',
                        style: TextStyle(
                          color: Colors.amber[300],
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white24, height: 1),
                // محتوای سه ستونه / کاردها
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        bool isWide = constraints.maxWidth > 560;
                        List<Widget> columns = [
                          // کادر اول: مالکیت (راست)
                          Expanded(
                            flex: isWide ? 1 : 0,
                            child: Container(
                              height: isWide ? null : 160,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1D24),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.amber.withOpacity(0.7), width: 1.5),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'اطلاعات مالکیت',
                                        style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          Navigator.pop(context);
                                          _showEditOwnerDialog();
                                        },
                                        child: const Icon(Icons.edit, color: Colors.amber, size: 14),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: SingleChildScrollView(
                                      child: Text(
                                        _ownerText,
                                        style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.4),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: isWide ? 0 : 8, width: isWide ? 8 : 0),
                          // کادر دوم: مجوزها و لوگو (وسط)
                          Expanded(
                            flex: isWide ? 1 : 0,
                            child: Container(
                              height: isWide ? null : 160,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1D24),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.purpleAccent.withOpacity(0.7), width: 1.5),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'مجوزها و نمادها',
                                        style: TextStyle(color: Colors.purpleAccent, fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                      InkWell(
                                        onTap: _pickAndSaveLogo,
                                        child: const Icon(Icons.add_photo_alternate, color: Colors.purpleAccent, size: 16),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Expanded(
                                    child: InkWell(
                                      onTap: _pickAndSaveLogo,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.05),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: Colors.white12),
                                        ),
                                        child: Center(
                                          child: _customLogoPath != null
                                              ? Image.file(File(_customLogoPath!), fit: BoxFit.contain)
                                              : Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: const [
                                                    Icon(Icons.verified, color: Colors.purpleAccent, size: 28),
                                                    SizedBox(height: 4),
                                                    Text(
                                                      'بارگذاری اینماد / مجوز\n(کلیک کنید)',
                                                      style: TextStyle(color: Colors.white54, fontSize: 9),
                                                      textAlign: TextAlign.center,
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: isWide ? 0 : 8, width: isWide ? 8 : 0),
                          // کادر سوم: ارتباط با ما (چپ)
                          Expanded(
                            flex: isWide ? 1 : 0,
                            child: Container(
                              height: isWide ? null : 160,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A1D24),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.blueAccent.withOpacity(0.7), width: 1.5),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'ارتباط با ما',
                                        style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          Navigator.pop(context);
                                          _showEditPhoneDialog();
                                        },
                                        child: const Icon(Icons.edit, color: Colors.blueAccent, size: 14),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  // دکمه تماس تلفنی با کلیک مستقیم
                                  InkWell(
                                    onTap: () async {
                                      final uri = Uri(scheme: 'tel', path: _phoneNumber);
                                      if (await canLaunchUrl(uri)) {
                                        await launchUrl(uri);
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.blueAccent.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.phone, color: Colors.blueAccent, size: 14),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              _phoneNumber,
                                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  // دکمه چت آنلاین / پشتیبانی
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blueAccent,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 6),
                                        textStyle: const TextStyle(fontSize: 11),
                                      ),
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => SupportScreen(
                                              apiClient: Provider.of<ApiClient>(context, listen: false),
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.chat, size: 13),
                                      label: const Text('پشتیبانی / چت'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ];

                        if (isWide) {
                          return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: columns);
                        } else {
                          return SingleChildScrollView(child: Column(children: columns));
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final apiClient = Provider.of<ApiClient>(context);
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF111318),
        body: Center(child: CircularProgressIndicator(color: Colors.amber)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF111318),
      appBar: AppBar(
        title: const Text('هاتف'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showHatefInfoDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const Ticker(text: 'خبر فوری'),
            BannerSlider(bannerService: BannerService(apiClient)),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                onPressed: () => _showHatefInfoDialog(context),
                icon: const Icon(Icons.info),
                label: const Text('نمایش پنجره اطلاعات هاتف', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
