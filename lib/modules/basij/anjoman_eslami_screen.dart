import 'package:flutter/material.dart';
import '../../widgets/shell_router.dart';


class AnjomanEslamiScreen extends StatefulWidget {
  const AnjomanEslamiScreen({Key? key}) : super(key: key);


  @override
  State<AnjomanEslamiScreen> createState() => _AnjomanEslamiScreenState();
}


class _AnjomanEslamiScreenState extends State<AnjomanEslamiScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;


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
                  onTap: () => _showAnjomanIntroDialog(context),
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


          _AnjomanArtworkTabs(controller: _tabController),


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


  // پنجره شناور «معرفی سازمان» اتحادیه انجمن‌های اسلامی دانش‌آموزان (طرح روشن و شاد)
  void _showAnjomanIntroDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black45,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE6F7F1), Color(0xFFF4FBFF), Color(0xFFEAF6FF)],
              ),
              border: Border.all(color: const Color(0xFF7FD1B9), width: 1.6),
              boxShadow: const [
                BoxShadow(color: Color(0x33007A5F), blurRadius: 20, offset: Offset(0, 10)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                    gradient: LinearGradient(colors: [Color(0xFF2BB673), Color(0xFF1E9E8F)]),
                  ),
                  child: Row(
                    children: const [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.groups_rounded, color: Color(0xFF1E9E8F), size: 20),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'اتحادیه انجمن‌های اسلامی دانش‌آموزان',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.5,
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
                      '''اتحادیه انجمن‌های اسلامی دانش‌آموزان، تشکلی دانش‌آموزی است که ریشه آن به انجمن‌های اسلامی مدارس پیش از پیروزی انقلاب اسلامی برمی‌گردد؛ این انجمن‌ها در جریان مبارزه علیه رژیم پیشین فعال بودند و پس از پیروزی انقلاب، در ۱۳ آبان ۱۳۵۸ با حمایت و عنایت امام خمینی (ره) در قالب اتحادیه شکل گرفتند.

اساسنامه این اتحادیه در سال ۱۳۷۴ به تصویب شورای عالی انقلاب فرهنگی رسید و این نهاد به عنوان سازمانی غیردولتی با شخصیت حقوقی مستقل، تحت نظارت عالیه مقام معظم رهبری و نماینده منصوب از سوی ایشان فعالیت می‌کند.

با آغاز جنگ تحمیلی، این تشکل به کانون جذب و اعزام دانش‌آموزان به جبهه تبدیل شد و در دوران دفاع مقدس نقش‌آفرینی کرد. در ساختار فعلی، شورای مرکزی عالی‌ترین مرجع سیاست‌گذاری است و دو نفر از اعضای آن از میان خود دانش‌آموزان انتخاب می‌شوند.''',
                      textAlign: TextAlign.justify,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.95,
                        color: Color(0xFF1F3B36),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFF1E9E8F),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'متوجه شدم',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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

class _AnjomanArtworkTabs extends StatelessWidget {
  const _AnjomanArtworkTabs({required this.controller});

  final TabController controller;

  static const _labels = <String>[
    'رویداد و خبرها',
    'گزارش تصویری',
    'فراخوان‌ها',
  ];
  // Edges of the artwork's three touch zones, in right-to-left order.
  static const _edges = <double>[986, 621, 333, 0];
  static const _artHeight = 187.0;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final animation = controller.animation!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = constraints.maxWidth / _edges.first;
              return SizedBox(
                width: constraints.maxWidth,
                height: _artHeight * scale,
                child: AnimatedBuilder(
                  animation: animation,
                  child: const Image(
                    image: AssetImage('assets/images/anjoman_tabbar.png'),
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                  builder: (context, artwork) {
                    final selection = reduceMotion
                        ? controller.index.toDouble()
                        : animation.value;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        artwork!,
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _AnjomanTabGlow(selection: selection),
                          ),
                        ),
                        for (var index = 0; index < _labels.length; index++)
                          Positioned(
                            left: _edges[index + 1] * scale,
                            width: (_edges[index] - _edges[index + 1]) * scale,
                            top: 0,
                            bottom: 0,
                            child: Semantics(
                              button: true,
                              selected: controller.index == index,
                              inMutuallyExclusiveGroup: true,
                              label: _labels[index],
                              child: Material(
                                type: MaterialType.transparency,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => controller.animateTo(
                                    index,
                                    duration: reduceMotion
                                        ? Duration.zero
                                        : const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AnjomanTabGlow extends CustomPainter {
  const _AnjomanTabGlow({required this.selection});

  final double selection;

  // Inset quadrilaterals follow the sloped top and sides of the reference.
  static const _outlines = <List<Offset>>[
    [Offset(627, 57), Offset(927, 78), Offset(970, 168), Offset(627, 168)],
    [Offset(340, 36), Offset(614, 55), Offset(614, 168), Offset(340, 168)],
    [Offset(17, 14), Offset(326, 35), Offset(326, 168), Offset(52, 168)],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _AnjomanArtworkTabs._edges.first,
        size.height / _AnjomanArtworkTabs._artHeight);
    for (var index = 0; index < _outlines.length; index++) {
      final strength = (1 - (selection - index).abs()).clamp(0.0, 1.0);
      if (strength == 0) continue;
      final path = Path()..addPolygon(_outlines[index], true);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.fromARGB((78 * strength).round(), 255, 244, 198),
              Color.fromARGB((12 * strength).round(), 255, 255, 255),
              Color.fromARGB((42 * strength).round(), 255, 214, 104),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(path.getBounds()),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 10
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
          ..color = Color.fromARGB((220 * strength).round(), 255, 219, 95),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 3.5
          ..color = Color.fromARGB((240 * strength).round(), 255, 249, 217),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AnjomanTabGlow oldDelegate) =>
      selection != oldDelegate.selection;
}
