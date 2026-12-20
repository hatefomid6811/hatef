import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../screens/announcements_tab_screen.dart';
import '../screens/hamyar_plan.dart';
import '../screens/hamyar_screen.dart';
import '../screens/hatef_about_screen.dart';
import 'hatef_info_dialog.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../services/api_client.dart';
import '../services/banner_service.dart';
import '../services/manager_popup_bootstrap.dart';
import 'app_bottom_nav.dart';
import 'app_drawer.dart';
import 'app_header.dart';
import 'hatef_motion.dart';
import 'hatef_popup.dart';
import 'banner_slot_widget.dart';
import 'school_artwork_dialog.dart';
import 'shell_router.dart';

/// پوستهٔ اصلی برنامه پس از ورود.
///
/// ساختار ثابت (مطابق اسپک تأییدشده):
/// - هدر ثابت در همهٔ صفحه‌ها: نام مدرسه + لوگو + کد مدرسه ([SchoolHeader]).
/// - نوار تیکر تمام‌عرض زیر هدر ([HeaderTickerBar]).
/// - منوی همبرگری ([AppDrawer]) با هشت آیتم.
/// - بنر مستطیلی بالای نوار پایین ([BannerSlotWidget] جایگاه rectangle_2).
/// - نوار پایین پنج‌تبی [AppBottomNav] — ترتیب و تعداد تب‌ها تغییر نمی‌کند.
///
/// صفحه‌های فرعی با [ShellRouter] داخل همین پوسته باز می‌شوند؛ بنابراین هدر و
/// نوار پایین در همهٔ صفحه‌ها ثابت می‌مانند.
class PersistentShell extends StatefulWidget {
  const PersistentShell({super.key, required this.apiClient});

  final ApiClient apiClient;

  @override
  State<PersistentShell> createState() => _PersistentShellState();
}

class _PersistentShellState extends State<PersistentShell>
    with WidgetsBindingObserver {
  static const Duration _refreshInterval = Duration(seconds: 30);
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  int _currentIndex = 4; // خانه (اندیس صفحه)

  /// تبدیل اندیس بصری نوار (۰=خانه از راست) به اندیس صفحه در _pages
  static const List<int> _visualToPage = [4, 3, 2, 1, 0];
  static const List<int> _pageToVisual = [4, 3, 2, 1, 0];
  UnreadUrgentNews _unreadUrgent = const UnreadUrgentNews.empty();
  int _unreadRequest = 0;
  int _schoolRevision = 0;
  bool _markingUrgent = false;
  Future<void> _urgentReadQueue = Future<void>.value();
  Timer? _refreshTimer;
  bool _showingUrgentPopup = false;

  String _userRole = 'student';
  List<dynamic> _bottomBannerSlides = const [];

  bool _returningHome = false;

  void _markHomeVisitedWhenOpeningSection() {
    if (_currentIndex == 4 && ShellRouter.canPop) _returningHome = true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ShellRouter.clear();
    ShellRouter.stack.addListener(_markHomeVisitedWhenOpeningSection);
    ApiClient.tenantChanges.addListener(_onSchoolChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ManagerPopupBootstrap.maybeShow(context,
          canPresent: () =>
              mounted &&
              _currentIndex == 4 &&
              !_returningHome &&
              !ShellRouter.canPop &&
              !_showingUrgentPopup &&
              _scaffoldKey.currentState?.isDrawerOpen == false &&
              ModalRoute.of(context)?.isCurrent == true));
    });
    _refreshUnreadState();
    _loadUserRole();
    _loadBottomBanner();
    _refreshTimer =
        Timer.periodic(_refreshInterval, (_) => _refreshUnreadState());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    ApiClient.tenantChanges.removeListener(_onSchoolChanged);
    ShellRouter.stack.removeListener(_markHomeVisitedWhenOpeningSection);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshUnreadState();
      _loadBottomBanner();
    }
  }

  /// نقش کاربر برای شاخهٔ مدیریتی منوی کناری.
  Future<void> _loadUserRole() async {
    try {
      final role = await _storage.read(key: 'user_role');
      if (!mounted) return;
      final normalized = (role ?? '').trim().toLowerCase();
      if (normalized.isNotEmpty) {
        setState(() => _userRole = normalized);
      }
    } catch (_) {
      // نقش پیش‌فرض: دانش‌آموز.
    }
  }

  /// بنر مستطیلی جایگاه دوم، بالای نوار پایین.
  Future<void> _loadBottomBanner() async {
    try {
      final grouped = await BannerService(widget.apiClient).groupedBanners();
      if (!mounted) return;
      final slides = grouped['rectangle_2'];
      if (slides is List) {
        setState(() => _bottomBannerSlides = slides);
      }
    } catch (_) {
      // بدون بنر هم چیدمان سالم می‌ماند.
    }
  }

  void _onSchoolChanged() {
    _schoolRevision++;
    _markingUrgent = false;
    _urgentReadQueue = Future<void>.value();
    setState(() => _unreadUrgent = const UnreadUrgentNews.empty());
    unawaited(_refreshUnreadState());
  }

  /// Keep the previous warning when a network request fails.
  Future<void> _refreshUnreadState() async {
    if (_markingUrgent) return;
    final request = ++_unreadRequest;
    final school = _schoolRevision;
    try {
      final result = await ApiClient.getUnreadUrgentNews();
      if (!mounted || request != _unreadRequest || school != _schoolRevision)
        return;
      setState(() => _unreadUrgent = result);
    } catch (_) {
      // A temporary network failure is not a read receipt.
    }
  }

  Future<void> _markUrgentAsRead(int id) async {
    _markingUrgent = true;
    _unreadRequest++;
    final school = _schoolRevision;
    final previous = _unreadUrgent;
    final wasUnread = previous.count > 0 &&
        (previous.ids.isEmpty || previous.ids.contains(id));
    if (wasUnread) {
      setState(() => _unreadUrgent = UnreadUrgentNews(
          count: previous.count - 1,
          ids: previous.ids.where((item) => item != id).toList()));
    }
    try {
      await ApiClient.markUrgentNewsAsRead(ids: [id]);
    } catch (_) {
      if (mounted && school == _schoolRevision) {
        setState(() => _unreadUrgent = previous);
      }
    } finally {
      if (mounted && school == _schoolRevision) {
        _markingUrgent = false;
        unawaited(_refreshUnreadState());
      }
    }
  }

  void _onItemTapped(int index) {
    if (index == 2) {
      unawaited(HatefInfoDialog.show(context));
      return;
    }
    final pageIndex = _visualToPage[(index < 0 || index > 4) ? 0 : index];
    if (index == AppBottomNav.urgentNewsIndex) {
      unawaited(_showUrgentPopup());
      return;
    }
    // انتخاب هر تب، پشتهٔ صفحه‌های فرعی را می‌بندد.
    ShellRouter.clear();
    if (pageIndex == _currentIndex) return;
    setState(() {
      if (_currentIndex == 4) _returningHome = true;
      _currentIndex = pageIndex;
    });
  }

  Future<void> _showUrgentPopup() async {
    if (_showingUrgentPopup || !mounted) return;
    _showingUrgentPopup = true;
    try {
      final school = _schoolRevision;
      Map<String, dynamic>? news;
      try {
        news = await ApiClient.getActiveUrgentNews();
      } catch (_) {
        if (!mounted || school != _schoolRevision) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('دریافت خبر فوری ممکن نشد. اتصال را بررسی کنید.')),
        );
        return;
      }
      if (!mounted ||
          school != _schoolRevision ||
          ModalRoute.of(context)?.isCurrent != true) return;
      final body = news?['body']?.toString().trim() ?? '';
      final id = int.tryParse('${news?['id']}');
      await showHatefPopup<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) => SchoolArtworkDialog(
          art: SchoolPopupArt.urgent,
          onClose: () => Navigator.of(dialogContext, rootNavigator: true).pop(),
          onPresented: () {
            if (id != null && body.isNotEmpty) {
              _urgentReadQueue = _urgentReadQueue.then((_) async {
                if (mounted && school == _schoolRevision) {
                  await _markUrgentAsRead(id);
                }
              });
            }
          },
          content: Text(
              body.isEmpty ? 'در حال حاضر خبر فوری فعالی ثبت نشده است.' : body),
        ),
      );
    } finally {
      _showingUrgentPopup = false;
    }
  }

  /// صفحه‌ها به‌صورت getter ساخته می‌شوند تا با تعویض `apiClient` کهنه نشوند.
  List<Widget> get _pages => [
        const ProfileScreen(),
        ValueListenableBuilder<String>(
          valueListenable: ApiClient.tenantChanges,
          builder: (context, tenant, child) {
            final storageKey = hamyarStorageKey(
              token: ApiClient.token,
              baseUrl: ApiClient.baseUrl,
              tenant: tenant,
            );
            return HamyarScreen(
              key: ValueKey(storageKey),
              storageKey: storageKey,
            );
          },
        ),
        const HatefAboutScreen(),
        AnnouncementsTabScreen(apiClient: widget.apiClient),
        HomeTileVisibility(
          visible: _currentIndex == 4,
          quickEntrance: _returningHome,
          child: const HomeScreen(),
        ),
      ];

  Widget _bottomBanner() {
    if (_bottomBannerSlides.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: BannerSlotWidget(
        slot: 'rectangle_2',
        slides: _bottomBannerSlides,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    final safeIndex =
        _currentIndex < 0 || _currentIndex >= pages.length ? 4 : _currentIndex;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return ShellScope(
      child: ValueListenableBuilder<List<Widget>>(
        valueListenable: ShellRouter.stack,
        builder: (context, stack, _) {
          final hasSubpage = stack.isNotEmpty;
          return PopScope(
            canPop: !hasSubpage,
            onPopInvoked: (didPop) {
              if (!didPop && ShellRouter.canPop) ShellRouter.pop();
            },
            // پس‌زمینهٔ ثابت در ریشهٔ صفحه: پشت هدر، بدنه و نوار پایین.
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/photo_1797189787450.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                Positioned.fill(
                  child: ColoredBox(
                    color: isDark
                        ? Colors.black.withOpacity(0.72)
                        : Colors.white.withOpacity(0.35),
                  ),
                ),
                Scaffold(
                  key: _scaffoldKey,
                  backgroundColor: Colors.transparent,
                  appBar: PreferredSize(
                    preferredSize: const SchoolHeader().preferredSize,
                    child: const HomeEntrance(child: SchoolHeader()),
                  ),
                  extendBodyBehindAppBar: false,
                  drawer: AppDrawer(userRole: _userRole),
                  body: Padding(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        const HomeEntrance(child: HeaderTickerBar()),
                        Expanded(
                          child: ShellBodyTransition(
                            child: hasSubpage
                                ? KeyedSubtree(
                                    key: ValueKey((stack.length, stack.last)),
                                    child: stack.last,
                                  )
                                : IndexedStack(
                                    key: const ValueKey('shell-tabs'),
                                    index: safeIndex,
                                    children: pages,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  bottomNavigationBar: AppBottomNav(
                    currentIndex: _pageToVisual[safeIndex],
                    onTap: _onItemTapped,
                    unreadUrgentCount: _unreadUrgent.count,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
