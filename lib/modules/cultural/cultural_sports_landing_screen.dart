import 'dart:math';

import 'package:flutter/material.dart';
import '../../widgets/tile_icon.dart';

import '../../services/api_client.dart';
import '../../services/banner_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/shell_router.dart';
import '../../widgets/app_header.dart';
import '../../widgets/banner_slot_widget.dart';
import '../support/support_screen.dart';
import '../sports/sports_screen.dart';
import 'cultural_screen.dart';

/// صفحهٔ فرود «فرهنگی و ورزشی».
///
/// چیدمان از بالا به پایین:
/// هدر مدرسه + نوار متحرک ← سه بنر دایره‌ای ← کاشی فرهنگی + جعبهٔ پیش‌نمایش
/// تصادفی ← کاشی ورزشی + جعبهٔ پیش‌نمایش تصادفی ← دو بنر مستطیلی ← نوار پایین.
/// تب‌های جزئیات قبلی (فرهنگی ۴ تب و ورزشی ۳ تب) دست‌نخورده باقی مانده‌اند و
/// همین کاشی‌ها به آن‌ها می‌روند.
class CulturalSportsLandingScreen extends StatefulWidget {
  const CulturalSportsLandingScreen({super.key});

  @override
  State<CulturalSportsLandingScreen> createState() =>
      _CulturalSportsLandingScreenState();
}

class _CulturalSportsLandingScreenState
    extends State<CulturalSportsLandingScreen> {
  final BannerService _bannerService = BannerService(ApiClient());
  final Random _random = Random();

  bool _loading = true;
  Map<String, dynamic> _banners = const <String, dynamic>{};

  /// پیش‌نمایش تصادفی هر بخش؛ با هر بار ورود به صفحه دوباره انتخاب می‌شود.
  Map<String, String>? _culturalPreview;
  Map<String, String>? _sportsPreview;

  static const List<Map<String, String>> _culturalPool = <Map<String, String>>[
    {
      'title': 'برگزاری جشن روز دانش‌آموز در مدرسه',
      'date': '۱۱ آبان ۱۴۰۳',
      'desc': 'مراسم روز دانش‌آموز با حضور مدیریت، دبیران و دانش‌آموزان همراه با اجرای سرود و مسابقات فرهنگی برگزار شد.',
    },
    {
      'title': 'تمرین گروه سرود ممتاز مدرسه برای مسابقات منطقه',
      'date': '۸ آبان ۱۴۰۳',
      'desc': 'گروه سرود مدرسه زیر نظر مربی هنری تمرینات فشردهٔ خود را آغاز کرد.',
    },
    {
      'title': 'مسابقات قرآنی مرحلهٔ آموزشگاهی (حفظ و قرائت)',
      'date': '۵ آبان ۱۴۰۳',
      'desc': 'ثبت‌نام مسابقات قرآن، عترت و نماز دانش‌آموزی از طریق پنل هوشمند آغاز شد.',
    },
    {
      'title': 'فراخوان مقاله و پژوهش دانش‌آموزی سال تحصیلی',
      'date': '۲ آبان ۱۴۰۳',
      'desc': 'از دانش‌آموزان پژوهشگر دعوت می‌شود مقالات خود را تا پایان آذر تحویل دهند.',
    },
  ];

  static const List<Map<String, String>> _sportsPool = <Map<String, String>>[
    {
      'title': 'قهرمانی تیم مدرسه در مسابقات فوتسال منطقه',
      'date': '۱۲ آبان ۱۴۰۳',
      'desc': 'تیم فوتسال آموزشگاه با پیروزی در فینال، مقام نخست مسابقات بین مدارس منطقه را کسب کرد.',
    },
    {
      'title': 'برنامهٔ مسابقات بسکتبال درون‌مدرسه‌ای',
      'date': '۱۰ آبان ۱۴۰۳',
      'desc': 'جدول کامل بازی‌های بسکتبال بین کلاس‌های دهم و یازدهم اعلام شد.',
    },
    {
      'title': 'مسابقات تنیس روی میز انفرادی دانش‌آموزان',
      'date': '۶ آبان ۱۴۰۳',
      'desc': 'ثبت‌نام مسابقات پینگ‌پنگ آغاز شده و رقابت‌ها روز پنجشنبه برگزار می‌شود.',
    },
    {
      'title': 'آغاز تمرینات آمادگی جسمانی صبحگاهی',
      'date': '۳ آبان ۱۴۰۳',
      'desc': 'تمرینات ورزش صبحگاهی هر روز پیش از شروع کلاس‌ها در حیاط مدرسه برگزار می‌شود.',
    },
  ];

  @override
  void initState() {
    super.initState();
    _pickPreviews();
    _loadBanners();
  }

  void _pickPreviews() {
    _culturalPreview = _culturalPool[_random.nextInt(_culturalPool.length)];
    _sportsPreview = _sportsPool[_random.nextInt(_sportsPool.length)];
  }

  Future<void> _loadBanners() async {
    final data = await _bannerService.groupedBanners();
    if (!mounted) return;
    setState(() {
      _banners = data;
      _loading = false;
    });
  }

  List<dynamic> _slot(String key) {
    final value = _banners[key];
    return value is List ? value : const <dynamic>[];
  }

  void _open(Widget page) => ShellRouter.push(context, page);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: ShellRouter.pageBackground(context, theme),
      appBar: ShellRouter.insideShell(context)
          ? null
          : SchoolHeader(
              title: 'فرهنگی و ورزشی',
              onSupportTap: () => _open(const SupportScreen()),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadBanners,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: <Widget>[
                  // ۱) سه بنر دایره‌ای
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: BannerSlotWidget(
                          slot: 'circle_1',
                          slides: _slot('circle_1'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: BannerSlotWidget(
                          slot: 'circle_2',
                          slides: _slot('circle_2'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: BannerSlotWidget(
                          slot: 'circle_3',
                          slides: _slot('circle_3'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ۲) کاشی فرهنگی + جعبهٔ پیش‌نمایش تصادفی
                  _SectionBlock(
                    tile: _SectionTile(
                      title: 'فرهنگی و پرورشی',
                      subtitle: 'اخبار، گروه‌های هنری، مسابقات و فراخوان‌ها',
                      icon: Icons.theater_comedy_outlined,
                      tileKey: 'parvareshi',
                      gradient: const <Color>[
                        Color(0xFF4F46E5),
                        Color(0xFF7C3AED),
                      ],
                      onTap: () => _open(const CulturalScreen()),
                    ),
                    preview: _culturalPreview,
                    onPreviewTap: () => _open(const CulturalScreen()),
                  ),
                  const SizedBox(height: 16),

                  // ۳) کاشی ورزشی + جعبهٔ پیش‌نمایش تصادفی
                  _SectionBlock(
                    tile: _SectionTile(
                      title: 'ورزشی',
                      subtitle: 'رویدادها، مسابقات و سنجش تناسب اندام',
                      icon: Icons.sports_soccer_outlined,
                      tileKey: 'sports',
                      gradient: const <Color>[
                        Color(0xFF0E7490),
                        Color(0xFF059669),
                      ],
                      onTap: () => _open(const SportsScreen()),
                    ),
                    preview: _sportsPreview,
                    onPreviewTap: () => _open(const SportsScreen()),
                  ),
                  const SizedBox(height: 20),

                  // ۴) دو بنر مستطیلی
                  BannerSlotWidget(
                    slot: 'rectangle_1',
                    slides: _slot('rectangle_1'),
                  ),
                  const SizedBox(height: 10),
                  BannerSlotWidget(
                    slot: 'rectangle_2',
                    slides: _slot('rectangle_2'),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: ShellRouter.insideShell(context)
          ? null
          : AppBottomNav(
              currentIndex: 4,
              onTap: (index) => Navigator.of(context).maybePop(),
            ),
    );
  }
}

/// کاشی رنگی بخش (فرهنگی / ورزشی).
class _SectionTile extends StatelessWidget {
  const _SectionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tileKey,
    required this.gradient,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String tileKey;
  final List<Color> gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: <Widget>[
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TileIcon(
                  moduleKey: tileKey,
                  fallbackIcon: icon,
                  color: Colors.white,
                  size: 92,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 11.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white70, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// کاشی + جعبهٔ پیش‌نمایش یک بخش.
class _SectionBlock extends StatelessWidget {
  const _SectionBlock({
    required this.tile,
    required this.preview,
    required this.onPreviewTap,
  });

  final Widget tile;
  final Map<String, String>? preview;
  final VoidCallback onPreviewTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        tile,
        const SizedBox(height: 10),
        if (item != null)
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onPreviewTap,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: theme.brightness == Brightness.dark
                        ? Colors.white12
                        : Colors.black12,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'پیشنهاد امروز',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          item['date'] ?? '',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: theme.hintColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item['title'] ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item['desc'] ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        height: 1.7,
                        color: theme.hintColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
