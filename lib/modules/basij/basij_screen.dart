// hatef_mobile/lib/modules/basij/basij_screen.dart
import 'package:flutter/material.dart';
import '../../widgets/app_header.dart';
import '../../widgets/ticker.dart';
import '../../widgets/app_bottom_nav.dart';


class BasijScreen extends StatefulWidget {
  const BasijScreen({Key? key}) : super(key: key);


  @override
  State<BasijScreen> createState() => _BasijScreenState();
}


class _BasijScreenState extends State<BasijScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;


  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }


  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }


  // نمایش پنجره شناور پاپ‌آپ (Overlay) برای معرفی سازمان انجمن اسلامی (مورد ۱)
  void _showOrganizationIntroDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.info_outline, color: Colors.indigo),
              SizedBox(width: 8),
              Text('معرفی سازمان انجمن اسلامی', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: const SingleChildScrollView(
            child: Text(
              "سازمان دانش‌آموزی انجمن اسلامی به عنوان تشکل رسمی دانش‌آموزی، با هدف رشد فکری، دینی و انقلابی نسل جوان در مدارس سراسر کشور فعالیت می‌کند.\n\nاین بخش به صورت متمرکز و استانی توسط ادمین والد به‌روزرسانی می‌گردد.",
              "متن معرفی سازمان انجمن اسلامی؛ این بخش توسط ادمین والد به‌روزرسانی می‌شود.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('متوجه شدم', style: TextStyle(color: Colors.indigo)),
            ),
          ],
        );
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(kToolbarHeight),
        child: AppHeader(title: 'انجمن اسلامی دانش‌آموزان'),
      ),
      body: Column(
        children: [
          // نوار اطلاع‌رسانی متحرک
          const Ticker(text: 'خبر فوری'),
          
          // سه آیکون و کاشی بالای صفحه
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // آیکون اول: معرفی سازمان (پنجره شناور)
                _buildTopTile(
                  title: 'معرفی سازمان',
                  iconData: Icons.assured_workload,
                  color: Colors.amber.shade700,
                  onTap: () => _showOrganizationIntroDialog(context),
                ),
                // آیکون دوم: رسانه (صفحه اختصاصی)
                _buildTopTile(
                  title: 'رسانه',
                  iconData: Icons.perm_media,
                  color: Colors.blue.shade700,
                  onTap: () {
                    // ناوبری به صفحه رسانه
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('ورود به بخش رسانه و گالری')),
                    );
                  },
                ),
                // آیکون سوم: نشریه دیجیتال
                _buildTopTile(
                  title: 'نشریه دیجیتال',
                  iconData: Icons.menu_book,
                  color: Colors.teal.shade700,
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('ورود به بخش نشریه دیجیتال')),
                    );
                  },
                ),
              ],
            ),
          ),


          // سه تب مصوب: رویداد و خبرها، گزارش تصویری، فراخوان‌ها
          TabBar(
            controller: _tabController,
            labelColor: Colors.indigo.shade800,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.indigo.shade800,
            tabs: const [
              Tab(text: 'رویداد و خبرها'),
              Tab(text: 'گزارش تصویری'),
              Tab(text: 'فراخوان‌ها'),
            ],
          ),


          // محتوای تب‌ها
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // تب اول: رویداد و خبرها
                _buildPlaceholderListView('رویداد و خبرها'),
                // تب دوم: گزارش تصویری
                _buildPlaceholderGalleryView(),
                // تب سوم: فراخوان‌ها
                _buildPlaceholderListView('فراخوان‌ها'),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(currentIndex: 0, onTap: (index) {}),
    );
  }


  Widget _buildTopTile({required String title, required IconData iconData, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: color.withOpacity(0.15),
            child: Icon(iconData, size: 30, color: color),
          ),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }


  Widget _buildPlaceholderListView(String categoryName) {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) {
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: Container(
              width: 50,
              height: 50,
              color: Colors.grey.shade300,
              child: const Icon(Icons.image, color: Colors.grey),
            ),
            title: Text('$categoryName شماره ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('موضوع فرهنگی و پرورشی - توضیحات نمونه جهت بارگذاری ادمین'),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              // باز شدن پنجره جزئیات پاپ‌آپ
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text('جزئیات $categoryName'),
                  content: Text('متن کامل و محتوای مربوط به آیتم شماره ${index + 1} که توسط ادمین بارگذاری شده است.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('بستن'))
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }


  Widget _buildPlaceholderGalleryView() {
    return ListView.builder(
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          height: 220,
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade900,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              const Center(child: Icon(Icons.photo_library, size: 64, color: Colors.white54)),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade800.withOpacity(0.85),
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                  ),
                  child: Text(
                    'گزارش تصویری رویداد شماره ${index + 1} - کادر بنفش توضیحات',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
