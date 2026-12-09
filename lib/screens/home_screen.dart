import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../modules/announcements/announcements_screen.dart';
import '../modules/cultural/cultural_screen.dart';
import '../modules/education/education_screen.dart';
import '../modules/media/media_screen.dart';
import '../modules/messages/messages_screen.dart';
import '../modules/skyroom/skyroom_screen.dart';
import '../services/api_client.dart';
import '../services/banner_service.dart';
import '../widgets/banner_slot_widget.dart';
import '../widgets/shell_router.dart';

/// صفحهٔ خانه: سه بنر دایره‌ای + شش کاشی (دو ستون × سه ردیف) + بنر مستطیلی.
///
/// کاشی‌ها با [ShellRouter] باز می‌شوند تا هدر ثابت و نوار پایین پنج‌تبی
/// حذف نشوند.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  List<(IconData, String, Widget)> _sections(ApiClientInstance apiClient) => [
        (
          Icons.campaign,
          'اعلانات و اخبار',
          AnnouncementsScreen(apiClient: apiClient)
        ),
        (Icons.chat_bubble_outline, 'پیام‌ها', const MessagesScreen()),
        (Icons.menu_book, 'آموزش و تکالیف', const EducationScreen()),
        (Icons.photo_library_outlined, 'رسانه و نشریه', const MediaScreen()),
        (Icons.videocam, 'کلاس آنلاین', const ClassOnlineScreen()),
        (Icons.sports_soccer, 'فرهنگی و ورزشی', const CulturalScreen()),
      ];

  @override
  Widget build(BuildContext context) {
    final apiClient = context.read<ApiClientInstance>();
    final bannerService = BannerService(apiClient);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return CustomScrollView(
      slivers: [
        // بنرها: سه جایگاه دایره‌ای در یک ردیف + بنر مستطیلی اول.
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

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                            child: BannerSlotWidget(
                                slot: 'circle_1', slides: circle1)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: BannerSlotWidget(
                                slot: 'circle_2', slides: circle2)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: BannerSlotWidget(
                                slot: 'circle_3', slides: circle3)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // بنر مستطیلی اول در جریان صفحه؛ بنر مستطیلی دوم ثابت
                    // بالای نوار پایین در PersistentShell است.
                    BannerSlotWidget(slot: 'rectangle_1', slides: rect1),
                  ],
                ),
              );
            },
          ),
        ),

        // شش کاشی در دو ستون و سه ردیف (۲×۳).
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          sliver: SliverGrid.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12.0,
            mainAxisSpacing: 12.0,
            childAspectRatio: 1.35,
            children: [
              for (final (icon, title, page) in _sections(apiClient))
                Builder(
                  builder: (context) {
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
                            onTap: () => ShellRouter.push(context, page),
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    icon,
                                    size: 42,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(height: 10),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: Text(
                                      title,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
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

        const SliverToBoxAdapter(child: SizedBox(height: 12)),
      ],
    );
  }
}
