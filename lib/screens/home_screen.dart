import 'package:flutter/material.dart';
import '../widgets/tile_icon.dart';
import '../widgets/hatef_motion.dart';
import '../utils/app_ui_standards.dart';
import 'package:provider/provider.dart';
import '../services/api_client.dart';
import '../services/banner_service.dart';
import '../widgets/ad_placements.dart';
import '../widgets/banner_slot_widget.dart';
import '../widgets/shell_router.dart';
import '../modules/announcements/announcements_screen.dart';
import '../modules/messages/messages_screen.dart';
import '../modules/education/education_screen.dart';
import '../modules/media/media_screen.dart';
import '../modules/skyroom/skyroom_screen.dart';
import '../modules/cultural/cultural_sports_landing_screen.dart';
import '../features/student_transport/transport_page.dart';
import 'hamyar_hub_screen.dart';

/// A tile in the shared home layout. Destinations are built on tap.
class HomeSection {
  const HomeSection(this.icon, this.title, this.destination,
      {this.notice, this.onOpen});

  final IconData icon;
  final String title;
  final WidgetBuilder destination;
  final String? notice;
  final VoidCallback? onOpen;
}

/// قالب مشترک خانه و صفحهٔ پوشه‌های همیار.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.sections, this.onOpenHamyar, this.hamyarAds = false});

  final List<HomeSection>? sections;
  final VoidCallback? onOpenHamyar;
  final bool hamyarAds;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _rectangleSlideDuration = Duration(milliseconds: 1100);
  static const _homeTopBannerSlot = 'rectangle_3';
  static const _homePadding = 16.0;
  static const _gridSpacing = 12.0;
  static const _tileAspectRatio = 0.92;
  late Future<Map<String, dynamic>> _banners;

  Future<Map<String, dynamic>> _loadBanners() =>
      BannerService(context.read<ApiClient>()).groupedBanners();

  @override
  void initState() {
    super.initState();
    _banners = _loadBanners();
    ApiClient.tenantChanges.addListener(_reloadBanners);
  }

  void _reloadBanners() {
    setState(() {
      _banners = _loadBanners();
    });
  }

  @override
  void dispose() {
    ApiClient.tenantChanges.removeListener(_reloadBanners);
    super.dispose();
  }

  List<dynamic> _slot(Map<String, dynamic>? data, String name) {
    final slides = data?[name];
    return slides is List ? slides : const <dynamic>[];
  }

  List<HomeSection> _sections(ApiClient apiClient) => [
        HomeSection(Icons.campaign, 'اعلانات و اخبار',
            (_) => AnnouncementsScreen(apiClient: apiClient)),
        HomeSection(Icons.chat_bubble_outline, 'پیام‌ها',
            (_) => const MessagesScreen()),
        HomeSection(
            Icons.menu_book, 'آموزش و تکالیف', (_) => const EducationScreen()),
        HomeSection(Icons.photo_library_outlined, 'رسانه و نشریه',
            (_) => const MediaScreen()),
        HomeSection(
            Icons.videocam, 'کلاس آنلاین', (_) => const ClassOnlineScreen(),
            notice: 'ماژول کلاس آنلاین در فاز دوم پروژه هاتف فعال خواهد شد'),
        HomeSection(Icons.sports_soccer, 'فرهنگی و ورزشی',
            (_) => const CulturalSportsLandingScreen()),
        HomeSection(Icons.directions_bus, 'سرویس دانش‌آموز',
            (_) => const TransportPage()),
        HomeSection(Icons.volunteer_activism_outlined, 'همیار',
            (_) => const HamyarHubScreen(),
            onOpen: widget.onOpenHamyar),
      ];

  @override
  Widget build(BuildContext context) {
    final apiClient = context.read<ApiClient>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sections = widget.sections ?? _sections(apiClient);
    final columns = widget.sections != null &&
            (sections.length < 3 ||
                MediaQuery.textScalerOf(context).scale(16) > 22)
        ? 2
        : 3;

    return CustomScrollView(
      slivers: [
        if (widget.hamyarAds)
          const SliverPadding(
            padding: EdgeInsets.all(_homePadding),
            sliver: SliverToBoxAdapter(child: AdPlacementRows([['D13', 'D14', 'D15']])),
          )
        else if (widget.sections == null)
        // بنرهای موجود تا زمان فعال‌سازی جایگاه‌های جدید نمایش داده می‌شوند.
        SliverToBoxAdapter(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _banners,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final data = snapshot.data;
              final topBannerSlides = _slot(data, _homeTopBannerSlot);

              return Padding(
                padding: const EdgeInsets.all(_homePadding),
                child: AdPlacementRows(
                  const [['D1', 'D2', 'D3'], ['M1']],
                  fallbacks: {
                    'D1': Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: BannerSlotWidget(
                            slot: 'circle_1',
                            slides: _slot(data, 'circle_1'),
                            slideEntry: BannerSlideEntry.fromRight,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: BannerSlotWidget(
                            slot: 'circle_2',
                            slides: _slot(data, 'circle_2'),
                            slideEntry: BannerSlideEntry.fromTop,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: BannerSlotWidget(
                            slot: 'circle_3',
                            slides: _slot(data, 'circle_3'),
                            slideEntry: BannerSlideEntry.fromLeft,
                          ),
                        ),
                      ],
                    ),
                    'M1': Padding(
                      padding: const EdgeInsets.only(top: _gridSpacing),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final rowWidth = constraints.maxWidth;
                          final tilesWidth = rowWidth - (columns - 1) * _gridSpacing;
                          if (tilesWidth <= 0) return const SizedBox.shrink();
                          final tileHeight = tilesWidth / columns / _tileAspectRatio;
                          if (topBannerSlides.isEmpty) {
                            return SizedBox(
                              key: const ValueKey(_homeTopBannerSlot),
                              width: rowWidth,
                              height: tileHeight,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: theme.cardColor,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: theme.dividerColor),
                                ),
                                child: Center(
                                  child: Text(
                                    'جایگاه تبلیغات',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                              ),
                            );
                          }
                          return BannerSlotWidget(
                            key: const ValueKey(_homeTopBannerSlot),
                            slot: _homeTopBannerSlot,
                            slides: topBannerSlides,
                            rectangleAspectRatio: rowWidth / tileHeight,
                            slideEntry: BannerSlideEntry.fromRight,
                            slideDuration: _rectangleSlideDuration,
                          );
                        },
                      ),
                    ),
                  },
                ),
              );
            },
          ),
        ),

        // بخش پایینی: شبکه کارت‌های ماژول‌ها با استانداردهای بصری یکپارچه و تمیز
        SliverPadding(
          padding: const EdgeInsets.symmetric(
              horizontal: _homePadding, vertical: 8.0),
          sliver: SliverGrid.count(
            crossAxisCount: columns,
            crossAxisSpacing: _gridSpacing,
            mainAxisSpacing: _gridSpacing,
            childAspectRatio: _tileAspectRatio,
            children: [
              for (var i = 0; i < sections.length; i++)
                HomeEntrance(
                  tileIndex: i,
                  child: _TilePressFeedback(
                    builder:
                        (context, pressed, onHighlightChanged, onActivate) {
                      final section = sections[i];
                      final icon = section.icon;
                      final title = section.title;
                      final isOnlineClass = section.notice != null;
                      return AnimatedContainer(
                        duration:
                            ReducedMotionHelper.shouldReduceMotion(context)
                                ? Duration.zero
                                : Duration(milliseconds: pressed ? 65 : 150),
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(16.0),
                          border: Border.all(
                            color: pressed
                                ? theme.colorScheme.primary.withOpacity(0.88)
                                : (isDark ? Colors.white12 : Colors.black12),
                            width: pressed ? 1.2 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary
                                  .withOpacity(pressed ? 0.32 : 0.0),
                              blurRadius: 10,
                            ),
                            BoxShadow(
                              color: isDark
                                  ? Colors.black26
                                  : Colors.black.withOpacity(0.05),
                              blurRadius: pressed ? 4.0 : 8.0,
                              offset: Offset(0, pressed ? 1 : 3),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16.0),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onHighlightChanged: onHighlightChanged,
                              onTap: () => onActivate(() {
                                if (isOnlineClass) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(section.notice!),
                                      duration: const Duration(seconds: 3),
                                    ),
                                  );
                                } else if (section.onOpen != null) {
                                  section.onOpen!();
                                } else {
                                  ShellRouter.push(
                                      context, section.destination(context));
                                }
                              }),
                              child: Stack(
                                children: [
                                  Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        if (isOnlineClass)
                                          const SizedBox(height: 24),
                                        Flexible(
                                          child: icon == Icons.volunteer_activism_outlined
                                              ? Icon(icon, size: 64,
                                                  color: theme.colorScheme.primary)
                                              : TileIcon(
                                                  moduleKey: _tileKeyFor(icon),
                                                  fallbackIcon: icon,
                                                  size: 84,
                                                  color: isOnlineClass
                                                      ? theme.colorScheme.primary
                                                          .withOpacity(0.5)
                                                      : theme.colorScheme.primary,
                                                ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          title,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: isOnlineClass
                                                ? theme.textTheme.titleMedium
                                                    ?.color
                                                    ?.withOpacity(0.6)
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
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.secondary
                                              .withOpacity(0.85),
                                          borderRadius:
                                              BorderRadius.circular(10),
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
                ),
            ],
          ),
        ),

        if (widget.hamyarAds)
          const SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
            sliver: SliverToBoxAdapter(child: AdPlacementRows([['M6'], ['S11', 'S12']])),
          )
        else if (widget.sections == null)
        SliverToBoxAdapter(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _banners,
            builder: (context, snapshot) {
              final data = snapshot.connectionState == ConnectionState.waiting
                  ? null
                  : snapshot.data;
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: AdPlacementRows(
                  const [['M2'], ['S1', 'S2']],
                  fallbacks: {
                    'M2': Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: BannerSlotWidget(
                        slot: 'rectangle_1',
                        slides: _slot(data, 'rectangle_1'),
                        slideEntry: BannerSlideEntry.fromRight,
                        slideDuration: _rectangleSlideDuration,
                      ),
                    ),
                    'S1': BannerSlotWidget(
                      slot: 'rectangle_2',
                      slides: _slot(data, 'rectangle_2'),
                      slideEntry: BannerSlideEntry.fromLeft,
                      slideDuration: _rectangleSlideDuration,
                    ),
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TilePressFeedback extends StatefulWidget {
  const _TilePressFeedback({required this.builder});

  final Widget Function(
    BuildContext,
    bool,
    ValueChanged<bool>,
    ValueChanged<VoidCallback>,
  ) builder;

  @override
  State<_TilePressFeedback> createState() => _TilePressFeedbackState();
}

class _TilePressFeedbackState extends State<_TilePressFeedback> {
  bool _highlighted = false;
  bool _activating = false;

  Future<void> _activate(VoidCallback action) async {
    if (_activating) return;
    final visible =
        context.getInheritedWidgetOfExactType<HomeTileVisibility>()?.visible;
    if (visible == false) return;
    if (ReducedMotionHelper.shouldReduceMotion(context)) {
      action();
      return;
    }

    // The outgoing home remains visible during the shell transition, so
    // feedback can finish there without delaying navigation.
    setState(() => _activating = true);
    action();
    await Future<void>.delayed(const Duration(milliseconds: 110));
    if (mounted) setState(() => _activating = false);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = ReducedMotionHelper.shouldReduceMotion(context);
    final pressed = _highlighted || _activating;
    return AnimatedScale(
      duration: reduceMotion
          ? Duration.zero
          : Duration(milliseconds: pressed ? 70 : 140),
      scale: pressed && !reduceMotion ? 0.92 : 1.0,
      curve: Curves.easeOut,
      child: widget.builder(context, pressed, (highlighted) {
        if (mounted && highlighted != _highlighted) {
          setState(() => _highlighted = highlighted);
        }
      }, _activate),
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
