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

/// یک کاشی صفحهٔ خانه.
class HomeTile {
  const HomeTile({
    required this.icon,
    required this.title,
    required this.page,
    this.badge,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final Widget page;

  /// برچسب کوچک روی کاشی (مثلاً «به زودی»).
  final String? badge;

  /// اگر `false` باشد کاشی غیرفعال است: کم‌رنگ می‌شود و با لمس باز نمی‌شود.
  final bool enabled;
}

/// صفحهٔ خانه: سه بنر دایره‌ای + شش کاشی (سه ستون × دو ردیف) + بنر مستطیلی.
///
/// کاشی‌ها با [ShellRouter] باز می‌شوند تا هدر ثابت و نوار پایین پنج‌تبی
/// حذف نشوند.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  List<HomeTile> _tiles(ApiClientInstance apiClient) => <HomeTile>[
        HomeTile(
          icon: Icons.campaign,
          title: 'اعلانات و اخبار',
          page: AnnouncementsScreen(apiClient: apiClient),
        ),
        const HomeTile(
          icon: Icons.chat_bubble_outline,
          title: 'پیام‌ها',
          page: MessagesScreen(),
        ),
        const HomeTile(
          icon: Icons.menu_book,
          title: 'آموزش و تکالیف',
          page: EducationScreen(),
        ),
        const HomeTile(
          icon: Icons.photo_library_outlined,
          title: 'رسانه و نشریه',
          page: MediaScreen(),
        ),
        const HomeTile(
          icon: Icons.videocam,
          title: 'کلاس آنلاین',
          page: ClassOnlineScreen(),
          badge: 'به زودی',
          enabled: false,
        ),
        const HomeTile(
          icon: Icons.sports_soccer,
          title: 'فرهنگی و ورزشی',
          page: CulturalScreen(),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final apiClient = context.read<ApiClientInstance>();
    final bannerService = BannerService(apiClient);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return CustomScrollView(
      slivers: [
        // بنرها: سه جایگاه دایره‌ای در یک ردیف.
        SliverToBoxAdapter(
          child: FutureBuilder<dynamic>(
            future: bannerService.groupedBanners(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                return const SizedBox(
                  height: 120,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final data = snapshot.data as Map<String, dynamic>? ?? {};
              final circle1 = data['circle_1'] ?? [];
              final circle2 = data['circle_2'] ?? [];
              final circle3 = data['circle_3'] ?? [];
              final rect1 = data['rectangle_1'] ?? [];

              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: BannerSlotWidget(
                              slot: 'circle_1', slides: circle1),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BannerSlotWidget(
                              slot: 'circle_2', slides: circle2),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: BannerSlotWidget(
                              slot: 'circle_3', slides: circle3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // بنر مستطیلی اول؛ بنر مستطیلی دوم ثابت بالای نوار پایین
                    // در PersistentShell است.
                    BannerSlotWidget(slot: 'rectangle_1', slides: rect1),
                  ],
                ),
              );
            },
          ),
        ),

        // شش کاشی در سه ستون و دو ردیف (۳×۲).
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8.0),
          sliver: SliverGrid.count(
            crossAxisCount: 3,
            crossAxisSpacing: 10.0,
            mainAxisSpacing: 14.0,
            childAspectRatio: 0.82,
            children: [
              for (final tile in _tiles(apiClient))
                _HomeTileCard(tile: tile, isDark: isDark),
            ],
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 12)),
      ],
    );
  }
}

class _HomeTileCard extends StatelessWidget {
  const _HomeTileCard({required this.tile, required this.isDark});

  final HomeTile tile;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final bool enabled = tile.enabled;

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? () => ShellRouter.push(context, tile.page) : null,
          child: Column(
          children: [
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isDark
                          ? scheme.surfaceContainerHighest
                          : scheme.primaryContainer.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDark ? Colors.white12 : Colors.black12,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        tile.icon,
                        size: 40,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  if (tile.badge != null)
                    Positioned(
                      top: -6,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            tile.badge!,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tile.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}
