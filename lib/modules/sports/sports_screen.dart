import '../messages/live_event_dialog.dart';
import 'package:flutter/material.dart';
import '../../widgets/app_tab_chips.dart';
import '../../services/api_client.dart';
import '../../widgets/app_header.dart';
import '../../widgets/banner_slot_widget.dart';
import '../../widgets/out_of_school_activity_report_dialog.dart';
import '../../widgets/shell_router.dart';
import 'fitness_dialog.dart';

class SportsScreen extends StatefulWidget {
  const SportsScreen({Key? key}) : super(key: key);
  @override
  State<SportsScreen> createState() => _SportsScreenState();
}

class _SportsScreenState extends State<SportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  List<Map<String, dynamic>> _newsItems = [];
  List<Map<String, dynamic>> _matchesItems = [];
  bool _fitnessDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });
    _fetchSportsData();
  }

  Future<void> _fetchSportsData() async {
    setState(() => _isLoading = true);
    try {
      try {
        final response = await ApiClient.get('/api/sports/content/');
        if (response != null && response is Map && response['results'] != null) {
          final List items = response['results'];
          _newsItems = items.where((i) => i['category'] == 'news').cast<Map<String, dynamic>>().toList();
          _matchesItems = items.where((i) => i['category'] == 'match').cast<Map<String, dynamic>>().toList();
        }
      } catch (_) {}
      if (_newsItems.isEmpty) _newsItems = [
        {'title':'برگزاری جشن روز دانش‌آموز در مدرسه شهید بهشتی','date':'۱۲ آبان ۱۴۰۳','desc':'مسابقات هیجان‌انگیز ورزشی جام فجر با حضور تیم‌های منتخب پایه‌های مختلف در سالن ورزشی برگزار گردید.','image':'assets/images/logo.webp'},
        {'title':'افتتاح آزمایشگاه علوم جدید در هنرستان','date':'۱۰ آبان ۱۴۰۳','desc':'تیم ورزشی آموزشگاه توانست مقام نخست مسابقات بین مدارس منطقه را کسب نماید.','image':'assets/images/logo.webp'},
        {'title':'موفقیت دانش‌آموزان در مسابقات علمی منطقه','date':'۶ آبان ۱۴۰۳','desc':'مسابقات قهرمانی درون‌مدرسه‌ای در رشته‌های مختلف با حضور پرشور دانش‌آموزان پیگیری شد.','image':'assets/images/logo.webp'},
      ];
      if (_matchesItems.isEmpty) _matchesItems = [
        {'title':'برنامه مسابقات بسکتبال درون‌مدرسه‌ای (هفته آینده)','date':'۱۰ آبان ۱۴۰۳','desc':'جدول کامل بازی‌های بسکتبال بین کلاس‌های دهم و یازدهم اعلام شد.','image':'assets/images/logo.webp'},
        {'title':'مسابقات تنیس روی میز انفرادی دانش‌آموزان','date':'۶ آبان ۱۴۰۳','desc':'ثبت‌نام مسابقات پینگ‌پنگ آغاز شده و رقابت‌ها روز پنجشنبه برگزار می‌گردد.','image':'assets/images/logo.webp'},
      ];
    } catch (e) { debugPrint('Error fetching sports data: $e'); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  Future<void> _openFitnessDialog() async {
    if (_fitnessDialogOpen) return;
    _fitnessDialogOpen = true;
    try {
      await showDialog<void>(
        context: context,
        barrierColor: const Color(0x99030B1C),
        builder: (_) => const FitnessDialog(),
      );
    } finally {
      _fitnessDialogOpen = false;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: ShellRouter.pageBackground(context, Theme.of(context)), floatingActionButton: FloatingActionButton.extended(onPressed: () { LiveEventDialog.show(context); }, icon: const Icon(Icons.campaign), label: const Text('ثبت گزارش زنده اردو / مسابقه')), body: SafeArea(child: Column(children: [
      Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(Icons.sports_soccer, color: Color(0xFF17325C), size: 20),
            SizedBox(width: 8),
            Text('ورزش', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF17325C))),
          ],
        ),
      ),
      Container(
        color: Colors.white,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = w * 137 / 700;
            return SizedBox(
              width: w,
              height: h,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset('assets/images/sports_tabs.jpg', fit: BoxFit.fill),
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    top: 0,
                    bottom: 0,
                    right: w / 3 * _tabController.index,
                    width: w / 3,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, -0.10),
                            radius: 0.90,
                            colors: [
                              Color(0xFFFFFBE8).withOpacity(0.80),
                              Color(0xFFFFE9A8).withOpacity(0.38),
                              Color(0xFFFFE9A8).withOpacity(0.0),
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                          border: const Border(
                            bottom: BorderSide(color: Color(0xFFE3C27A), width: 3),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: Row(
                      textDirection: TextDirection.rtl,
                      children: List.generate(3, (i) {
                        const labels = ['رویدادها و اخبار', 'مسابقات ورزشی', 'تناسب اندام'];
                        void select() {
                          _tabController.animateTo(i);
                          if (i == 2) _openFitnessDialog();
                        }
                        return Expanded(
                          child: Semantics(
                            button: true,
                            selected: _tabController.index == i,
                            label: labels[i],
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: select,
                              child: const SizedBox.expand(),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    Expanded(child: _isLoading ? const Center(child:CircularProgressIndicator()) : TabBarView(controller:_tabController,children:[_buildListView(_newsItems, paletteIndex: 11),_buildListView(_matchesItems, paletteIndex: 12),_buildFitnessPanelTab()])),
    const BannerSlotWidget(slot:'rectangle_2', slides: const <dynamic>[]),
  ])));

  Widget _buildListView(
    List<Map<String, dynamic>> items, {
    required int paletteIndex,
  }) {
    if(items.isEmpty) return const Center(child:Text('موردی برای نمایش وجود ندارد',style:TextStyle(color:Colors.grey,fontSize:13)));
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 5),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final title = item['title']?.toString() ?? '';
        final date = item['date']?.toString() ?? '';
        final description = item['desc']?.toString() ?? '';
        final image = item['image']?.toString().trim() ?? '';
        final scheme = Uri.tryParse(image)?.scheme;
        final isNetworkImage = scheme == 'https' || scheme == 'http';
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AppTabCard(
            palette: AppTabPalettes.of(paletteIndex),
            title: title,
            date: date.isEmpty ? null : date,
            icon: Icons.sports_soccer,
            imageUrl: isNetworkImage ? image : null,
            imageAsset: image.startsWith('assets/') ? image : 'assets/images/logo.webp',
            onTap: () => _showDetailModal(context, title, date, description),
          ),
        );
      },
    );
  }

  Widget _buildFitnessPanelTab() => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: AppTabCard(
            palette: AppTabPalettes.of(11),
            title: 'تناسب اندام و پایش سلامت',
            subtitle: 'ثبت مشخصات و مشاهدهٔ روند ماهانه',
            icon: Icons.monitor_heart_outlined,
            onTap: _openFitnessDialog,
          ),
        ),
      );

  void _showDetailModal(BuildContext context,String title,String date,String description) => showModalBottomSheet(context:context,isScrollControlled:true,backgroundColor:Colors.transparent,builder:(context)=>Container(padding:const EdgeInsets.all(20),decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(20))),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold),textAlign:TextAlign.right),const SizedBox(height:8),Text(date,textAlign:TextAlign.right),const Divider(height:24),Text(description,textAlign:TextAlign.right,style:const TextStyle(fontSize:14,height:1.6)),const SizedBox(height:24),ElevatedButton(onPressed:()=>Navigator.pop(context),child:const Text('متوجه شدم'))])));
}
