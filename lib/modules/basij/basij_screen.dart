// hatef_mobile/lib/modules/basij/basij_screen.dart
import 'package:flutter/material.dart';
import '../../widgets/app_header.dart';
import '../../widgets/shell_router.dart';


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



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // SchoolHeader خودش PreferredSizeWidget است؛ ارتفاعش را خودش اعلام می‌کند.
      appBar: ShellRouter.subpageAppBar(context, 'انجمن اسلامی دانش‌آموزان'),
      body: Column(
        children: [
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
                  onTap: () => _showBasijIntroDialog(context),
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
    );
  }


  // پنجره شناور «معرفی سازمان» بسیج دانش‌آموزی
  void _showBasijIntroDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFFFFFDF7), Color(0xFFFFF3DC), Color(0xFFFFE7B8)],
              ),
              border: Border.all(color: const Color(0xFFE9A93B), width: 1.4),
              boxShadow: const [
                BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 8)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(21)),
                    gradient: LinearGradient(colors: [Color(0xFFF9D976), Color(0xFFE9A93B)]),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.star_rounded, color: Color(0xFF0B3D2E), size: 22),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'معرفی سازمان بسیج دانش‌آموزی',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0B3D2E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Text(
                      '''پیشینه شکل‌گیری بسیج دانش‌آموزی به سال ۱۳۵۸ و تشکیل بسیج مستضعفین بازمی‌گردد؛ با صدور فرمان امام خمینی در پنجم آذر ۱۳۵۸، پایگاه‌های مقاومت در مساجد، ادارات، کارخانه‌ها و مدارس به صورت مردمی شکل گرفت و با شروع جنگ تحمیلی، پایگاه‌های مقاومت در مدارس برای جذب، آموزش و اعزام دانش‌آموزان واجد شرایط به جبهه‌ها فعال شدند. در دوران هشت‌ساله دفاع مقدس بیش از ۵۵۰ هزار دانش‌آموز به جبهه‌ها اعزام شدند که بیش از ۳۶ هزار نفر شهید و مفقودالاثر و ۲۸۵۳ نفر جانباز و ۲۴۳۳ نفر آزاده بودند.

با انسجام ساختار بسیج مستضعفین، دفتر بسیج دانش‌آموزی به عنوان رده‌ای مستقل شکل گرفت و در سال ۱۳۶۳ با تصویب تبصره ۲ ماده یک قانون نظام وظیفه، آموزش آمادگی دفاعی برای دانش‌آموزان در دستور کار قرار گرفت. در سال ۱۳۷۱ توافق‌نامه‌ای میان نیروی مقاومت بسیج و وزارت آموزش و پرورش امضا شد و در پایان سال تحصیلی ۷۴-۷۳ بیش از ۱۲ هزار دفتر بسیج دانش‌آموزی با نزدیک به ۱.۵ میلیون عضو تشکیل شد. مجلس شورای اسلامی نیز در سال ۱۳۷۵ ماده‌واحده‌ای برای حمایت و گسترش بسیج دانش‌آموزی تصویب کرد و در سال ۱۳۷۷ این نهاد به عنوان سازمان بسیج دانش‌آموزی به فعالیت خود ادامه داد. بر اساس منابع، فرم کنونی این سازمان در سال ۱۳۶۹ تأسیس شد و امروزه به عنوان گسترده‌ترین تشکل دانش‌آموزی کشور شناخته می‌شود.''',
                      textAlign: TextAlign.justify,
                      style: const TextStyle(fontSize: 13.5, height: 1.9, color: Color(0xFF3A2A0A)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFFD4AF37),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'بستن',
                        style: TextStyle(color: Color(0xFF0B3D2E), fontWeight: FontWeight.bold),
                      ),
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
