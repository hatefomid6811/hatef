import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_client.dart';
import '../services/banner_service.dart';
import '../widgets/banner_slider.dart';
import '../widgets/hatef_info_dialog.dart';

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
    HatefInfoDialog.show(context);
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

    // هدر ثابت مدرسه از PersistentShell می‌آید؛ اینجا فقط محتوا رندر می‌شود.
    return Scaffold(
      backgroundColor: const Color(0xFF111318),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: const Icon(Icons.info_outline, color: Colors.white70),
                onPressed: () => _showHatefInfoDialog(context),
              ),
            ),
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
