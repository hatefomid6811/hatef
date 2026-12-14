import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../screens/announcements_tab_screen.dart';
import '../screens/hatef_about_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../services/api_client.dart';
import '../services/banner_service.dart';
import 'app_bottom_nav.dart';
import 'app_drawer.dart';
import 'app_header.dart';
import 'banner_slot_widget.dart';
import 'principal_dashboard_shell.dart';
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
  static const Duration _refreshInterval = Duration(minutes: 3);
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  int _currentIndex = 4; // خانه
  int _unreadUrgentCount = 0;
  bool _refreshing = false;
  Timer? _refreshTimer;
  bool _showingUrgentPopup = false;

  String _userRole = 'student';
  List<dynamic> _bottomBannerSlides = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ShellRouter.clear();
    _refreshUnreadState();
    _loadUserRole();
    _loadBottomBanner();
    _refreshTimer =
        Timer.periodic(_refreshInterval, (_) => _refreshUnreadState());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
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

  /// تعداد خبرهای فوری خوانده‌نشده؛ در خطا مقدار قبلی حفظ می‌شود.
  Future<void> _refreshUnreadState() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final result = await ApiClient.getUnreadUrgentNews();
      if (!mounted) return;
      if (result.count != _unreadUrgentCount) {
        setState(() => _unreadUrgentCount = result.count);
      }
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _markUrgentAsRead({bool force = false}) async {
    if (_unreadUrgentCount == 0 && !force) return;
    final previous = _unreadUrgentCount;
    if (previous > 0) setState(() => _unreadUrgentCount = 0);
    try {
      await ApiClient.markUrgentNewsAsRead();
      await _refreshUnreadState();
    } catch (_) {
      if (!mounted || previous == 0) return;
      setState(() => _unreadUrgentCount = previous);
    }
  }

  void _onItemTapped(int index) {
    if (index == AppBottomNav.urgentNewsIndex) {
      unawaited(_showUrgentPopup());
      return;
    }
    // انتخاب هر تب، پشتهٔ صفحه‌های فرعی را می‌بندد.
    ShellRouter.clear();
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  Future<void> _showUrgentPopup() async {
    if (_showingUrgentPopup || !mounted) return;
    _showingUrgentPopup = true;
    try {
      Map<String, dynamic>? news;
      try {
        news = await ApiClient.getActiveUrgentNews();
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('دریافت خبر فوری ممکن نشد. اتصال را بررسی کنید.')),
        );
        return;
      }
      if (!mounted) return;
      if (news == null || (news['body']?.toString().trim().isEmpty ?? true)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('در حال حاضر خبر فوری فعالی ثبت نشده است.')),
        );
        return;
      }
      unawaited(_markUrgentAsRead(force: true));
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) => Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            clipBehavior: Clip.antiAlias,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460, maxHeight: 620),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/urgent_news.webp',
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'خبر فوری',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 21, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Flexible(
                          child: SingleChildScrollView(
                            child: Text(
                              news!['body'].toString(),
                              textAlign: TextAlign.start,
                              style:
                                  const TextStyle(fontSize: 16, height: 1.8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            child: const Text('بستن'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } finally {
      _showingUrgentPopup = false;
    }
  }

  /// صفحه‌ها به‌صورت getter ساخته می‌شوند تا با تعویض `apiClient` کهنه نشوند.
  List<Widget> get _pages => [
        const ProfileScreen(),
        const PrincipalDashboardShell(),
        const HatefAboutScreen(),
        AnnouncementsTabScreen(apiClient: widget.apiClient),
        const HomeScreen(),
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
            child: Scaffold(
              appBar: const SchoolHeader(),
              // بدنه از بالای صفحه (پشت هدر) شروع می‌شود تا پس‌زمینهٔ ثابت
              // تمام‌صفحه باشد و هدر روی آن شیشه‌ای بنشیند.
              extendBodyBehindAppBar: true,
              drawer: AppDrawer(userRole: _userRole),
              body: Stack(
                children: [
                  // پس‌زمینهٔ ثابت سراسری برنامه (تصویر مدرسه + پوشش محو).
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/photo_1797189787450.webp',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (_, __, ___) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                  Positioned.fill(
                    child: ColoredBox(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Colors.black.withOpacity(0.72)
                          : Colors.white.withOpacity(0.55),
                    ),
                  ),
                  Padding(
                    // چون بدنه پشت هدر کشیده شده، محتوا از زیر هدر شروع شود.
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top +
                          SchoolHeader.totalHeight,
                    ),
                    child: Column(
                    children: [
                      // تیکر تمام‌عرض دقیقاً زیر هدر (خارج از هدر، مطابق اسپک).
                      const HeaderTickerBar(),
                      Expanded(
                        child: hasSubpage
                            ? stack.last
                            : IndexedStack(index: safeIndex, children: pages),
                      ),
                    ],
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _bottomBanner(),
                  AppBottomNav(
                    currentIndex: safeIndex,
                    onTap: _onItemTapped,
                    unreadUrgentCount: _unreadUrgentCount,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
