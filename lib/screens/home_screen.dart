import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../services/banner_service.dart';
import '../widgets/banner_slot_widget.dart';
import '../modules/announcements/announcements_screen.dart';
import '../modules/messages/messages_screen.dart';
import '../modules/education/education_screen.dart';
import '../modules/media/media_screen.dart';
import '../modules/media/gallery_detail_screen.dart';
import '../modules/media/digital_magazine_screen.dart';
import '../modules/media/wall_newspaper_screen.dart';
import '../modules/skyroom/skyroom_screen.dart';
import '../modules/cultural/cultural_screen.dart';
import '../modules/sports/sports_screen.dart';
import '../modules/basij/basij_screen.dart';

/// قالب صفحهٔ اصلی هاتف: ۵ جایگاه بنر + شبکهٔ ۱۳ کاشی گرافیکی.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// کاشی‌هایی که صفحه‌شان هنوز ساخته نشده و فقط «به‌زودی» هستند.
  static const Set<String> _comingSoon = <String>{
    'کلاس آنلاین',
    'انجمن‌ها',
    'پادکست',
  };

  /// آیکون‌های گرافیکی سه‌بعدی کاشی‌ها.
  /// برای عوض کردن هر آیکون فقط فایل PNG هم‌نام را در
  /// `assets/images/tiles/` جایگزین کن (بدون تغییر کد).
  static const Map<String, String> _tileAssets = <String, String>{
    'اعلانات و اخبار': 'assets/images/tiles/announcements.png',
    'پیام‌ها': 'assets/images/tiles/messages.png',
    'آموزش و تکالیف': 'assets/images/tiles/education.png',
    'رسانه و نشریه': 'assets/images/tiles/media.png',
    'گالری تصاویر': 'assets/images/tiles/gallery.png',
    'مجله دیجیتال': 'assets/images/tiles/magazine.png',
    'روزنامه دیواری': 'assets/images/tiles/newspaper.png',
    'کلاس آنلاین': 'assets/images/tiles/online.png',
    'فرهنگی': 'assets/images/tiles/cultural.png',
    'ورزشی': 'assets/images/tiles/sports.png',
    'بسیج و پرورشی': 'assets/images/tiles/parvareshi.png',
    'انجمن‌ها': 'assets/images/tiles/anjoman.png',
    'پادکست': 'assets/images/tiles/podcast.png',
  };

  /// آیکون جایگزین (اگر PNG نبود یا خراب بود).
  static const Map<String, IconData> _tileFallbackIcons = <String, IconData>{
    'اعلانات و اخبار': Icons.campaign,
    'پیام‌ها': Icons.chat_bubble_outline,
    'آموزش و تکالیف': Icons.menu_book,
    'رسانه و نشریه': Icons.photo_library_outlined,
    'گالری تصاویر': Icons.image_outlined,
    'مجله دیجیتال': Icons.auto_stories_outlined,
    'روزنامه دیواری': Icons.newspaper,
    'کلاس آنلاین': Icons.videocam,
    'فرهنگی': Icons.theater_comedy_outlined,
    'ورزشی': Icons.sports_soccer,
    'بسیج و پرورشی': Icons.volunteer_activism_outlined,
    'انجمن‌ها': Icons.groups_outlined,
    'پادکست': Icons.podcasts,
  };

  /// ۱۳ کاشی به ترتیب نمایش. مقدار `null` یعنی صفحه هنوز ساخته نشده.
  List<(String, Widget?)> _sections(ApiClient apiClient) => <(String, Widget?)>[
        ('اعلانات و اخبار', AnnouncementsScreen(apiClient: apiClient)),
        ('پیام‌ها', const MessagesScreen()),
        ('آموزش و تکالیف', const EducationScreen()),
        ('رسانه و نشریه', const MediaScreen()),
        ('گالری تصاویر', const GalleryDetailScreen()),
        ('مجله دیجیتال', const DigitalMagazineScreen()),
        ('روزنامه دیواری', const WallNewspaperScreen()),
        ('کلاس آنلاین', const ClassOnlineScreen()),
        ('فرهنگی', const CulturalScreen()),
        ('ورزشی', const SportsScreen()),
        ('بسیج و پرورشی', const BasijScreen()),
        ('انجمن‌ها', null),
        ('پادکست', null),
      ];

  @override
  Widget build(BuildContext context) {
    final ApiClient apiClient = context.read<ApiClient>();
    final BannerService bannerService = BannerService(apiClient);
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return CustomScrollView(
      slivers: <Widget>[
        // جایگاه‌های بنر (۵ اسلات سرور-محور)
        SliverToBoxAdapter(
          child: FutureBuilder<dynamic>(
            future: bannerService.groupedBanners(),
            builder: (BuildContext context, AsyncSnapshot<dynamic> snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final Map<String, dynamic> data =
                  (snapshot.data as Map<String, dynamic>?) ?? <String, dynamic>{};
              final List<dynamic> circle1 = _asList(data['circle_1']);
              final List<dynamic> circle2 = _asList(data['circle_2']);
              final List<dynamic> circle3 = _asList(data['circle_3']);
              final List<dynamic> rect1 = _asList(data['rectangle_1']);
              final List<dynamic> rect2 = _asList(data['rectangle_2']);

              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: BannerSlotWidget(slot: 'circle_1', slides: circle1),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: BannerSlotWidget(slot: 'circle_2', slides: circle2),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: BannerSlotWidget(slot: 'circle_3', slides: circle3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    BannerSlotWidget(slot: 'rectangle_1', slides: rect1),
                    const SizedBox(height: 8),
                    BannerSlotWidget(slot: 'rectangle_2', slides: rect2),
                  ],
                ),
              );
            },
          ),
        ),

        // شبکهٔ ۱۳ کاشی
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10.0,
              mainAxisSpacing: 10.0,
              childAspectRatio: 0.82,
            ),
            delegate: SliverChildBuilderDelegate(
              (BuildContext context, int index) {
                final List<(String, Widget?)> sections = _sections(apiClient);
                final String title = sections[index].$1;
                final Widget? page = sections[index].$2;
                final bool soon = _comingSoon.contains(title) || page == null;
                final String? asset = _tileAssets[title];
                final IconData fallbackIcon =
                    _tileFallbackIcons[title] ?? Icons.apps;

                return _HomeTile(
                  title: title,
                  assetPath: asset,
                  fallbackIcon: fallbackIcon,
                  dimmed: soon,
                  badge: soon ? 'به‌زودی' : null,
                  isDark: isDark,
                  onTap: () {
                    if (soon) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('ماژول «$title» در فاز بعدی پروژه هاتف فعال می‌شود'),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => page!),
                    );
                  },
                );
              },
              childCount: 13,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }

  static List<dynamic> _asList(dynamic value) =>
      value is List ? value : <dynamic>[];
}

/// یک کاشی گرافیکی صفحهٔ اصلی.
class _HomeTile extends StatelessWidget {
  const _HomeTile({
    required this.title,
    required this.assetPath,
    required this.fallbackIcon,
    required this.dimmed,
    required this.isDark,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String? assetPath;
  final IconData fallbackIcon;
  final bool dimmed;
  final bool isDark;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black12,
          width: 1.0,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: isDark
                ? Colors.black26
                : Colors.black.withOpacity(0.05),
            blurRadius: 8.0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.0),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: <Widget>[
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Opacity(
                        opacity: dimmed ? 0.45 : 1.0,
                        child: assetPath == null
                            ? Icon(
                                fallbackIcon,
                                size: 42,
                                color: theme.colorScheme.primary,
                              )
                            : Image.asset(
                                assetPath!,
                                width: 64,
                                height: 64,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                                errorBuilder: (
                                  BuildContext context,
                                  Object error,
                                  StackTrace? stack,
                                ) =>
                                    Icon(
                                  fallbackIcon,
                                  size: 42,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: dimmed
                                ? theme.textTheme.bodySmall?.color
                                    ?.withOpacity(0.6)
                                : null,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondary.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
