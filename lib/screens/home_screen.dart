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
import '../modules/basij/basij_screen.dart';
import '../modules/sports/sports_screen.dart';

/// قالب صفحه اصلی (Home Screen) هماهنگ با ساختار واقعی پروژه هاتف
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// کاشی‌هایی که فعلاً غیرفعالند و پیام «به‌زودی» می‌دهند.
  static const Set<String> _comingSoon = <String>{
    'کلاس آنلاین',
    'انجمن‌ها',
    'پادکست',
  };

  List<(IconData, String, Widget)> _sections(ApiClient apiClient) => [
        (Icons.campaign, 'اعلانات و اخبار', AnnouncementsScreen(apiClient: apiClient)),
        (Icons.chat_bubble_outline, 'پیام‌ها', const MessagesScreen()),
        (Icons.menu_book, 'آموزش و تکالیف', const EducationScreen()),
        (Icons.photo_library_outlined, 'رسانه و نشریه', const MediaScreen()),
        (Icons.collections_outlined, 'گالری تصاویر', const GalleryDetailScreen()),
        (Icons.auto_stories_outlined, 'مجله دیجیتال', const DigitalMagazineScreen()),
        (Icons.newspaper, 'روزنامه دیواری', const WallNewspaperScreen()),
        (Icons.videocam, 'کلاس آنلاین', const ClassOnlineScreen()),
        (Icons.theater_comedy_outlined, 'فرهنگی', const CulturalScreen()),
        (Icons.sports_soccer, 'ورزشی', const SportsScreen()),
        (Icons.volunteer_activism_outlined, 'بسیج و پرورشی', const BasijScreen()),
        (Icons.groups_outlined, 'انجمن‌ها', const SizedBox.shrink()),
        (Icons.podcasts_outlined, 'پادکست', const SizedBox.shrink()),
      ];

  /// آیکون‌های گرافیکی سه‌بعدی کاشی‌های صفحه اصلی.
  /// برای عوض کردن هر آیکون فقط فایل PNG هم‌نام را در
  /// assets/images/tiles/ جایگزین کن (بدون تغییر کد).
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

  @override
  Widget build(BuildContext context) {
    final apiClient = context.read<ApiClient>();
    final bannerService = BannerService(apiClient);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: FutureBuilder<dynamic>(
            future: bannerService.groupedBanners(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                return const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final data = snapshot.data as Map<String, dynamic>? ?? {};
              final circle1 = data['circle_1'] ?? []
;
              final circle2 = data['circle_2'] ?? [];
              final circle3 = data['circle_3'] ?? [];
              final rect1 = data['rectangle_1'] ?? [];
              final rect2 = data['rectangle_2'] ?? [];

              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(child: BannerSlotWidget(slot: 'circle_1', slides: circle1)),
                        const SizedBox(width: 8),
                        Expanded(child: BannerSlotWidget(slot: 'circle_2', slides: circle2)),
                        const SizedBox(width: 8),
                        Expanded(child: BannerSlotWidget(slot: 'circle_3', slides: circle3)),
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
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          sliver: SliverGrid.count(
            crossAxisCount: 3,
            crossAxisSpacing: 10.0,
            mainAxisSpacing: 10.0,
            childAspectRatio: 0.80,
            children: [
              for (final (icon, title, page) in _sections(apiClient))
                Builder(
                  builder: (context) {
                    final bool isComingSoon = _comingSoon.contains(title);
                    final String? tileAsset = _tileAssets[title];
                    return Container(
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(16.0),
                        border: Border.all(
                          color: isDark ? Colors.white12 : Colors.black12,
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark ? Colors.black26 : Colors.black.withOpacity(0.05),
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
                            onTap: () {
                              if (isComingSoon) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('ماژول «$title» در فاز دوم پروژه هاتف فعال خواهد شد'),
                                    duration: const Duration(seconds: 3),
                                  ),
                                );
                              } else {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => page),
                                );
                              }
                            },
                            child: Stack(
                              children: [
                                Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Opacity(
                                        opacity: isComingSoon ? 0.45 : 1.0,
                                        child: tileAsset == null
                                            ? Icon(icon,
                                                size: 42,
                                                color: theme.colorScheme.primary,
                                              )
                                            : Image.asset(
                                                tileAsset,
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
                                                  icon,
                                                  size: 42,
                                                  color: theme.colorScheme.primary,
                                                ),
                                              ),
                                      ),
                                      const SizedBox(height: 8),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                        child: Text(
                                          title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.bold,
                                            color: isComingSoon
                                                ? theme.textTheme.bodySmall?.color?.withOpacity(0.6)
                                                : null,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isComingSoon)
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.secondary.withOpacity(0.85),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'به‌زودی',
                                        style: TextStyle(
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
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}
