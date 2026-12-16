import '../messages/live_event_dialog.dart';
import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../widgets/app_header.dart';
import '../../widgets/banner_slot_widget.dart';
import '../../widgets/out_of_school_activity_report_dialog.dart';
import '../../widgets/shell_router.dart';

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
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  bool _hasAnalyzed = false;
  double _calculatedBmi = 0.0, _idealWeight = 0.0;
  String _bmiStatus = '';

  @override
  @override
  void initState() { super.initState(); _tabController = TabController(length: 3, vsync: this); _tabController.addListener(() { if (mounted) setState(() {}); }); _fetchSportsData(); }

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

  void _calculateFitness() {
    final heightCm = double.tryParse(_heightController.text), weightKg = double.tryParse(_weightController.text);
    final age = int.tryParse(_ageController.text);
    if (heightCm == null || heightCm <= 0 || weightKg == null || weightKg <= 0 || age == null || age <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لطفاً مقادیر معتبر و صحیح برای قد، وزن و سن وارد کنید'))); return;
    }
    final bmi = weightKg / ((heightCm / 100) * (heightCm / 100));
    setState(() { _calculatedBmi = bmi; _idealWeight = (heightCm - 100) * .9; _hasAnalyzed = true;
      _bmiStatus = bmi < 18.5 ? 'کمبود وزن (لاغر)' : bmi < 25 ? 'وزن طبیعی و ایده‌آل' : bmi < 30 ? 'دارای اضافه وزن' : 'نیازمند توجه جدی و برنامه ورزشی'; });
  }

  @override
  void dispose() { _tabController.dispose(); _heightController.dispose(); _weightController.dispose(); _ageController.dispose(); super.dispose(); }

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
                          ),
                          border: const Border(
                            bottom: BorderSide(color: Color(0xFFE3C27A), width: 3),
                          ),
                        ),
                      ),
                    ),
                  ),
                    children: List.generate(3, (i) {
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            setState(() => _tabController.animateTo(i));
                          },
                          child: const SizedBox.expand(),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    Expanded(child: _isLoading ? const Center(child:CircularProgressIndicator()) : TabBarView(controller:_tabController,children:[_buildListView(_newsItems),_buildListView(_matchesItems),_buildFitnessPanelTab()])),
    const BannerSlotWidget(slot:'rectangle_2', slides: const <dynamic>[]),
  ])));

  Widget _buildListView(List<Map<String,dynamic>> items) {
    if(items.isEmpty) return const Center(child:Text('موردی برای نمایش وجود ندارد',style:TextStyle(color:Colors.grey,fontSize:13)));
    const colors=[Color(0xFFE3F2FD),Color(0xFFE8F5E9),Color(0xFFFFF3E0),Color(0xFFF3E5F5)];
    return ListView.builder(padding:const EdgeInsets.all(12),itemCount:items.length,itemBuilder:(context,index){final item=items[index];return Container(margin:const EdgeInsets.only(bottom:12),decoration:BoxDecoration(color:colors[index%4],borderRadius:BorderRadius.circular(16)),child:InkWell(borderRadius:BorderRadius.circular(16),onTap:()=>_showDetailModal(context,item['title']??'',item['date']??'',item['desc']??''),child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[Text(item['title']??'',textAlign:TextAlign.right,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,fontWeight:FontWeight.bold)),const SizedBox(height:8),Text(item['date']??'',style:const TextStyle(fontSize:11,color:Colors.grey))])),const SizedBox(width:12),ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.asset(item['image']??'assets/images/logo.webp',width:75,height:75,fit:BoxFit.cover,errorBuilder:(c,e,s)=>const Icon(Icons.sports_soccer,color:Colors.indigo,size:32)))]))));});
  }

  Widget _buildFitnessPanelTab() => SingleChildScrollView(padding:const EdgeInsets.all(16),child:Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xFF0F172A),borderRadius:BorderRadius.circular(20)),child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
    const Text('تناسب اندام و پایش سلامت',style:TextStyle(fontSize:16,fontWeight:FontWeight.bold,color:Colors.white)),const SizedBox(height:16),
    Row(children:[Expanded(child:_field('سن','سال',_ageController,Icons.cake)),const SizedBox(width:8),Expanded(child:_field('وزن','کیلوگرم',_weightController,Icons.monitor_weight)),const SizedBox(width:8),Expanded(child:_field('قد','سانتی‌متر',_heightController,Icons.height))]),
    const SizedBox(height:12),SizedBox(width:double.infinity,child:ElevatedButton(onPressed:_calculateFitness,child:const Text('تایید و محاسبه آنالیز'))),const SizedBox(height:16),
    Text(_hasAnalyzed?'شاخص BMI: ${_calculatedBmi.toStringAsFixed(1)}\nوضعیت: $_bmiStatus\nوزن ایده‌آل: ${_idealWeight.toStringAsFixed(1)} کیلوگرم':'لطفاً مشخصات خود را وارد کرده و دکمه محاسبه را لمس کنید.',style:const TextStyle(color:Colors.white70,fontSize:12,height:1.6),textAlign:TextAlign.right),
  ])));

  Widget _field(String label,String unit,TextEditingController controller,IconData icon) => TextField(controller:controller,keyboardType:TextInputType.number,style:const TextStyle(color:Colors.white,fontSize:12),textAlign:TextAlign.center,decoration:InputDecoration(labelText:label,hintText:unit,prefixIcon:Icon(icon),filled:true,fillColor:const Color(0xFF1E293B),border:OutlineInputBorder(borderRadius:BorderRadius.circular(8),borderSide:BorderSide.none)));

  void _showDetailModal(BuildContext context,String title,String date,String description) => showModalBottomSheet(context:context,isScrollControlled:true,backgroundColor:Colors.transparent,builder:(context)=>Container(padding:const EdgeInsets.all(20),decoration:const BoxDecoration(color:Colors.white,borderRadius:BorderRadius.vertical(top:Radius.circular(20))),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold),textAlign:TextAlign.right),const SizedBox(height:8),Text(date,textAlign:TextAlign.right),const Divider(height:24),Text(description,textAlign:TextAlign.right,style:const TextStyle(fontSize:14,height:1.6)),const SizedBox(height:24),ElevatedButton(onPressed:()=>Navigator.pop(context),child:const Text('متوجه شدم'))])));
}
