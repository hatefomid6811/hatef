import 'package:flutter/material.dart';
import '../widgets/tile_icon.dart';
import 'package:provider/provider.dart';
import '../services/api_client.dart';
import '../services/banner_service.dart';
import '../widgets/banner_slot_widget.dart';
import '../widgets/banner_fallback.dart';
import '../widgets/shell_router.dart';
import '../modules/announcements/announcements_screen.dart';
import '../modules/messages/messages_screen.dart';
import '../modules/education/education_screen.dart';
import '../modules/media/media_screen.dart';
import '../modules/skyroom/skyroom_screen.dart';
import '../modules/cultural/cultural_sports_landing_screen.dart';

/// قالب صفحه اصلی (Home Screen) هماهنگ با ساختار واقعی پروژه هاتف
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  List<(IconData, String, Widget)> _sections(ApiClient apiClient) => [
        (Icons.campaign, 'اعلانات و اخبار', AnnouncementsScreen(apiClient: apiClient)),
        (Icons.chat_bubble_outline, 'پیام‌ها', const MessagesScreen()),
        (Icons.menu_book, 'آموزش و تکالیف', const EducationScreen()),
        (Icons.photo_library_outlined, 'رسانه و نشریه', const MediaScreen()),
        (Icons.videocam, 'کلاس آنلاین', const ClassOnlineScreen()),
        (Icons.sports_soccer, 'فرهنگی و ورزشی', const CulturalSportsLandingScreen()),
      ];

  @override
  Widget build(BuildContext context) {
    final apiClient = context.read<ApiClient>();
    final bannerService = BannerService(apiClient);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return CustomScrollView(
      slivers: [
        // بخش بالایی: جایگاه‌های بنر و اسلایدرها
        SliverToBoxAdapter(
          child: FutureBuilder<dynamic>(
            future: bannerService.groupedBanners(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final data = snapshot.data as Map<String, dynamic>? ?? {};
              final circle1 = data['circle_1'] ?? [];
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
                  ],
                ),
              );
            },
          ),
        ),
        
        // بخش پایینی: شبکه کارت‌های ماژول‌ها با استانداردهای بصری یکپارچه و تمیز
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          sliver: SliverGrid.count(
            crossAxisCount: 3,
            crossAxisSpacing: 12.0,
            mainAxisSpacing: 12.0,
            childAspectRatio: 0.92,
            children: [
              for (final (icon, title, page) in _sections(apiClient))
                Builder(
                  builder: (context) {
                    final isOnlineClass = (title == 'کلاس آنلاین');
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
                              if (isOnlineClass) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('ماژول کلاس آنلاین در فاز دوم پروژه هاتف فعال خواهد شد'),
                                    duration: Duration(seconds: 3),
                                  ),
                                );
                              } else {
                                ShellRouter.push(context, page);
                              }
                            },
                            child: Stack(
                              children: [
                                Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (isOnlineClass) const SizedBox(height: 24),
                                      Flexible(
                                        child: TileIcon(
                                          moduleKey: _tileKeyFor(icon),
                                          fallbackIcon: icon,
                                          size: 84,
                                          color: isOnlineClass
                                              ? theme.colorScheme.primary.withOpacity(0.5)
                                              : theme.colorScheme.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        title,
                                        style: theme.textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: isOnlineClass
                                              ? theme.textTheme.titleMedium?.color?.withOpacity(0.6)
                                              : null,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                                if (isOnlineClass)
                                  Positioned(
                                    top: 2,
                                    right: 10,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.secondary.withOpacity(0.85),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'به‌زودی',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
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
      
        // دو بنر مستطیلی: زیر شبکهٔ شش‌کاشی و بالای نوار ناوبری پایین.
        SliverToBoxAdapter(
          child: FutureBuilder(
            future: BannerService(apiClient).groupedBanners(),
            builder: (context, snapshot) {
              final dynamic data = snapshot.data ?? const <String, dynamic>{};
              final List rect1 = (data['rectangle_1'] as List?) ?? const [];
              final List rect2 = (data['rectangle_2'] as List?) ?? const [];
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  children: [
                    if (rect1.isNotEmpty)
                      BannerSlotWidget(slot: 'rectangle_1', slides: rect1)
                    else
                      const BannerFallback(slot: 'rectangle_1'),
                    const SizedBox(height: 8),
                    if (rect2.isNotEmpty)
                      BannerSlotWidget(slot: 'rectangle_2', slides: rect2)
                    else
                      const BannerFallback(slot: 'rectangle_2'),
                  ],
                ),
              );
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  children: [
                    if (rect1.isNotEmpty)
                      BannerSlotWidget(slot: 'rectangle_1', slides: rect1),
                    if (rect1.isNotEmpty && rect2.isNotEmpty)
                      const SizedBox(height: 8),
                    if (rect2.isNotEmpty)
                      BannerSlotWidget(slot: 'rectangle_2', slides: rect2),
                  ],
                ),
              );
            },
          ),
        ),
],
    );
  }
}

String _tileKeyFor(IconData icon) {
  if (icon == Icons.campaign) return 'announcements';
  if (icon == Icons.chat_bubble_outline) return 'messages';
  if (icon == Icons.menu_book) return 'education';
  if (icon == Icons.photo_library_outlined) return 'media';
  if (icon == Icons.videocam) return 'online';
  return 'cultural';
}
