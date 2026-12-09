// در فایل hatef_mobile/lib/modules/anjoman/anjoman_admin_form_screen.dart
import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../utils/app_ui_standards.dart';
import '../../widgets/shell_router.dart';

class AnjomanAdminFormScreen extends StatefulWidget {
  final String provinceCode; // کد استان انتخاب شده (01 تا 31)

  const AnjomanAdminFormScreen({Key? key, required this.provinceCode}) : super(key: key);

  @override
  State<AnjomanAdminFormScreen> createState() => _AnjomanAdminFormScreenState();
}

class _AnjomanAdminFormScreenState extends State<AnjomanAdminFormScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // کنترلرهای فرم محتوا
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _producersController = TextEditingController();
  
  // کنترلرهای Ticker (۴ جمله متنی)
  final _ticker1Controller = TextEditingController();
  final _ticker2Controller = TextEditingController();
  final _ticker3Controller = TextEditingController();
  final _ticker4Controller = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _bodyController.dispose();
    _producersController.dispose();
    _ticker1Controller.dispose();
    _ticker2Controller.dispose();
    _ticker3Controller.dispose();
    _ticker4Controller.dispose();
    super.dispose();
  }

  Future<void> _submitContent(String type) async {
    setState(() => _isLoading = true);
    try {
      Map<String, dynamic> payload = {
        'province_code': widget.provinceCode,
        'content_type': type,
        'title': _titleController.text.trim(),
        'body': _bodyController.text.trim(),
        'producers': _producersController.text.trim(),
      };

      if (type == 'ticker') {
        payload['ticker_sentence_1'] = _ticker1Controller.text.trim();
        payload['ticker_sentence_2'] = _ticker2Controller.text.trim();
        payload['ticker_sentence_3'] = _ticker3Controller.text.trim();
        payload['ticker_sentence_4'] = _ticker4Controller.text.trim();
      }

      await ApiClient.instance.post('/api/messages/province-anjoman/', payload);
      
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('محتوا با موفقیت بارگذاری و به‌روزرسانی شد.')),
      );
      
      // پاکسازی فرم
      _titleController.clear();
      _bodyController.clear();
      _producersController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در ثبت محتوا: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShellRouter.insideShell(context) ? null : AppBar(
        title: Text('مدیریت محتوای انجمن (استان ${widget.provinceCode})'),
        backgroundColor: Colors.indigo,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'اخبار و رویدادها'),
            Tab(text: 'گزارش تصویری'),
            Tab(text: 'فراخوان‌ها'),
            Tab(text: 'رسانه و نشریه'),
            Tab(text: 'نوار متحرک (Ticker)'),
            Tab(text: 'معرفی سازمان'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStandardForm('news', 'بارگذاری خبر و رویداد جدید'),
          _buildGalleryForm(),
          _buildStandardForm('call', 'ثبت فراخوان جدید'),
          _buildMediaMagazineForm(),
          _buildTickerForm(),
          _buildStandardForm('intro', 'ویرایش معرفی سازمان'),
        ],
      ),
    );
  }

  Widget _buildStandardForm(String type, String titleText) {
    return Padding(
      padding: EdgeInsets.all(AppUiStandards.pageHorizontalPadding),
      child: ListView(
        children: [
          Text(titleText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'عنوان موضوع', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyController,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'متن کامل / جزئیات (AlertDialog)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _isLoading ? null : () => _submitContent(type),
            child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('انتشار و به‌روزرسانی', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildGalleryForm() {
    return Padding(
      padding: EdgeInsets.all(AppUiStandards.pageHorizontalPadding),
      child: ListView(
        children: [
          const Text('بارگذاری گزارش تصویری', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 12),
          // کانتینر پیش‌نمایش عکس با ارتفاع دقیق 228 پیکسل مطابق استاندارد
          Container(
            height: 228,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              border: Border.all(color: Colors.indigo),
              borderRadius: BorderRadius.circular(AppUiStandards.cardRadius),
            ),
            child: const Center(
              child: Icon(Icons.add_a_photo, size: 50, color: Colors.indigo),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'عنوان تصویر', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          // کادر بنفش زیرنویس (Purple Caption Box)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.indigo.shade50,
              border: Border.all(color: Colors.indigo.shade200),
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextField(
              controller: _bodyController,
              decoration: const InputDecoration(
                labelText: 'کادر زیرنویس تصویری',
                border: InputBorder.none,
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _isLoading ? null : () => _submitContent('gallery'),
            child: const Text('ثبت گزارش تصویری', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaMagazineForm() {
    return Padding(
      padding: EdgeInsets.all(AppUiStandards.pageHorizontalPadding),
      child: ListView(
        children: [
          const Text('رسانه و نشریه دیجیتال', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'عنوان رسانه / نشریه', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _producersController,
            decoration: const InputDecoration(labelText: 'عوامل تهیه‌کننده (تولیدکنندگان)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              // منطق انتخاب و بارگذاری فایل‌ها و تصاویر نامحدود
            },
            icon: const Icon(Icons.upload_file),
            label: const Text('بارگذاری فایل‌ها و تصاویر نامحدود'),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _isLoading ? null : () => _submitContent('media'),
            child: const Text('ثبت و انتشار رسانه', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildTickerForm() {
    return Padding(
      padding: EdgeInsets.all(AppUiStandards.pageHorizontalPadding),
      child: ListView(
        children: [
          const Text('تنظیمات نوار متحرک (Ticker - ۴ جمله)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 12),
          TextField(
            controller: _ticker1Controller,
            decoration: const InputDecoration(labelText: 'جمله متنی اول', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ticker2Controller,
            decoration: const InputDecoration(labelText: 'جمله متنی دوم', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ticker3Controller,
            decoration: const InputDecoration(labelText: 'جمله متنی سوم', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ticker4Controller,
            decoration: const InputDecoration(labelText: 'جمله متنی چهارم', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: _isLoading ? null : () => _submitContent('ticker'),
            child: const Text('به‌روزرسانی نوار متحرک', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
