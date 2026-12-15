import 'package:flutter/material.dart';
import '../basij/basij_screen.dart';
import '../../widgets/app_header.dart';
import '../../widgets/shell_router.dart';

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
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: ShellRouter.pageBackground(context, theme),
      appBar: ShellRouter.subpageAppBar(context, 'فرهنگی و پرورشی'),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
          : Column(
              children: [
                // ۱) سه تشکل، از راست: تشکل‌ها ← بسیج دانش‌آموزی ← انجمن اسلامی
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildOrgCard(
                          title: 'تشکل‌ها',
                          image: 'assets/images/banners/circle_3.jpg',
                          onTap: () => _showAssociationDialog(
                              context,
                              'تشکل‌ها',
                              'تشکل‌های دانش‌آموزی مدرسه شامل بسیج دانش‌آموزی، انجمن اسلامی و شورای دانش‌آموزی است.'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildOrgCard(
                          title: 'بسیج دانش‌آموزی',
                          image: 'assets/images/banners/circle_2.jpg',
                          onTap: () =>
                              ShellRouter.push(context, const BasijScreen()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildOrgCard(
                          title: 'انجمن اسلامی دانش‌آموزان',
                          image: 'assets/images/banners/circle_1.jpg',
                          onTap: () => _showAssociationDialog(
                              context,
                              'انجمن اسلامی دانش‌آموزان',
                              'برنامه‌ها و فعالیت‌های انجمن اسلامی دانش‌آموزان دبیرستان'),
                        ),
                      ),
                    ],
                  ),
                ),

                // ۲) تیتر بخش با خط‌های دو طرف
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Divider(
                            color: Color(0xFFD7DEEA), thickness: 1, height: 1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'فرهنگی و پرورشی',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo.shade900,
                          ),
                        ),
                      ),
                      const Expanded(
                        child: Divider(
                            color: Color(0xFFD7DEEA), thickness: 1, height: 1),
                      ),
                    ],
                  ),
                ),

                // ۳) چهار چیپ قرصی، از راست: اخبار ← گروه‌های هنری ← مسابقات ← فراخوان‌ها
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: Colors.indigo,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: const Color(0xFF475569),
                    labelStyle: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.bold),
                    unselectedLabelStyle: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w500),
                    labelPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    tabs: const [
                      Tab(text: 'اخبار و رویدادها'),
                      Tab(text: 'گروه‌های هنری'),
                      Tab(text: 'مسابقات'),
                      Tab(text: 'فراخوان‌ها'),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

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

  /// کارت تشکل: تصویر دایره‌ای + برچسب زیر آن.
  Widget _buildOrgCard({
    required String title,
    required String image,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: Image.asset(
                  image,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 72,
                    height: 72,
                    color: const Color(0xFFEEF2FF),
                    child: const Icon(Icons.groups_outlined,
                        color: Colors.indigo, size: 30),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  height: 1.45,
                  color: Colors.indigo.shade900,
                ),
              ),
            ],
          ),
        ),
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
