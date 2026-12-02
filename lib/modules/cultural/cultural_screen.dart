import 'package:flutter/material.dart';
import '../sports/sports_screen.dart';
import '../basij/basij_screen.dart';

class CulturalScreen extends StatefulWidget {
  const CulturalScreen({Key? key}) : super(key: key);

  @override
  State<CulturalScreen> createState() => _CulturalScreenState();
}

class _CulturalScreenState extends State<CulturalScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;

  List<Map<String, String>> _newsItems = [
    {
      'id': '1',
      'title': 'برگزاری جشن روز دانش‌آموز در مدرسه',
      'date': '۱۱ آبان ۱۴۰۳',
      'desc': 'مراسم باشکوه روز دانش‌آموز با حضور مدیریت محترم، دبیران و دانش‌آموزان عزیز همراه با اجرای سرود و مسابقات فرهنگی برگزار گردید.',
      'image': 'assets/images/logo.webp',
    },
  ];

  List<Map<String, String>> _artGroupsItems = [
    {
      'id': '2',
      'title': 'تمرین گروه سرود ممتاز مدرسه جهت مسابقات منطقه',
      'date': '۸ آبان ۱۴۰۳',
      'desc': 'گروه سرود مدرسه زیر نظر مربی هنری تمرینات فشرده خود را آغاز نمودند.',
      'image': 'assets/images/logo.webp',
    },
  ];

  List<Map<String, String>> _competitionsItems = [
    {
      'id': '3',
      'title': 'مسابقات قرآنی مرحله آموزشگاهی (حفظ و قرائت)',
      'date': '۵ آبان ۱۴۰۳',
      'desc': 'ثبت‌نام مسابقات قرآن، عترت و نماز دانش‌آموزی از طریق پنل هوشمند آغاز شد.',
      'image': 'assets/images/logo.webp',
    },
  ];

  List<Map<String, String>> _callsItems = [
    {
      'id': '4',
      'title': 'فراخوان مقاله و پژوهش دانش‌آموزی سال تحصیلی',
      'date': '۲ آبان ۱۴۰۳',
      'desc': 'از تمامی دانش‌آموزان پژوهشگر دعوت می‌شود مقالات خود را تا پایان آذر ماه تحویل دهند.',
      'image': 'assets/images/logo.webp',
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchTenantCulturalData();
  }

  Future<void> _fetchTenantCulturalData() async {
    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 500));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        title: const Text('فرهنگی و پرورشی', style: TextStyle(color: Color(0xFF1E293B), fontSize: 16, fontWeight: FontWeight.bold)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios, size: 18, color: Colors.black87), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Expanded(child: _buildAssociationButton(title: 'انجمن اسلامی', icon: Icons.school_outlined, color: const Color(0xFFE3F2FD), borderColor: const Color(0xFF90CAF9), onTap: () => _showAssociationDialog(context, 'انجمن اسلامی', 'برنامه‌ها و فعالیت‌های انجمن اسلامی دانش‌آموزان دبیرستان'))),
                      const SizedBox(width: 12),
                      Expanded(child: _buildAssociationButton(title: 'بسیج دانش‌آموزی', icon: Icons.star_outline_rounded, color: const Color(0xFFE8F5E9), borderColor: const Color(0xFFA5D6A7), onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const BasijScreen()),
                      ))),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: _buildAssociationButton(
                      title: 'ورزشی',
                      icon: Icons.sports_soccer,
                      color: const Color(0xFFFFF3E0),
                      borderColor: const Color(0xFFFFCC80),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SportsScreen()),
                      ),
                    ),
                  ),
                ),
                Container(
                  color: Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    labelColor: Colors.indigo,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: Colors.indigo,
                    indicatorWeight: 3,
                    labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.normal),
                    tabs: const [Tab(text: 'اخبار و رویدادها'), Tab(text: 'گروه‌های هنری'), Tab(text: 'مسابقات'), Tab(text: 'فراخوان‌ها')],
                  ),
                ),
                Expanded(
                  child: TabBarView(controller: _tabController, children: [
                    _buildListView(_newsItems, 'اخبار و رویدادها'),
                    _buildListView(_artGroupsItems, 'گروه‌های هنری'),
                    _buildListView(_competitionsItems, 'مسابقات'),
                    _buildListView(_callsItems, 'فراخوان‌ها'),
                  ]),
                ),
              ],
            ),
    );
  }

  Widget _buildAssociationButton({required String title, required IconData icon, required Color color, required Color borderColor, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor, width: 1)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 20, color: Colors.indigo.shade800),
          const SizedBox(width: 8),
          Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.indigo.shade900)),
        ]),
      ),
    );
  }

  Widget _buildListView(List<Map<String, String>> items, String categoryName) {
    if (items.isEmpty) {
      return Center(child: Text('مطلبی در بخش "$categoryName" ثبت نشده است.\nمستأجر می‌تواند از پنل مدیریت مطالب خود را اضافه کند.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.5)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6, offset: const Offset(0, 2))]),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _showDetailModal(context, item['title']!, item['date']!, item['desc']!),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(item['title']!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)), textAlign: TextAlign.right, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [Text(item['date']!, style: const TextStyle(fontSize: 11, color: Colors.grey)), const SizedBox(width: 4), const Icon(Icons.calendar_today_outlined, size: 11, color: Colors.grey)]),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 70,
                      height: 70,
                      color: Colors.grey.shade100,
                      child: Image.asset(item['image'] ?? 'assets/images/logo.webp', fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_outlined, color: Colors.grey, size: 28)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showDetailModal(BuildContext context, String title, String date, String description) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87), textAlign: TextAlign.right),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [Text(date, style: const TextStyle(fontSize: 12, color: Colors.grey)), const SizedBox(width: 4), const Icon(Icons.calendar_today_outlined, size: 12, color: Colors.grey)]),
          const Divider(height: 24),
          Text(description, style: const TextStyle(fontSize: 14, color: Colors.black54, height: 1.6), textAlign: TextAlign.right),
          const SizedBox(height: 24),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), onPressed: () => Navigator.pop(context), child: const Text('متوجه شدم', style: TextStyle(color: Colors.white, fontSize: 14))),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  void _showAssociationDialog(BuildContext context, String title, String desc) {
    _showDetailModal(context, title, 'واحد فعال مدرسه', desc);
  }
}
