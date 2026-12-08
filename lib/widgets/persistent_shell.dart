import 'principal_dashboard_shell.dart';
import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

import '../features/admin_dashboard/screens/principal_web_dashboard.dart';
import '../screens/announcements_tab_screen.dart';
import '../screens/hatef_about_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../services/api_client.dart';
import 'app_bottom_nav.dart';

/// پوستهٔ اصلی برنامه پس از ورود: پنج تب با نوار پایین پایدار.
///
/// - بَج «خبر فوری» از سرور خوانده می‌شود ([_refreshUnreadState]).
/// - با بازگشت برنامه از پس‌زمینه دوباره تازه‌سازی می‌شود.
/// - با لمس تب خبر فوری، خوانده‌شده علامت می‌خورد (خوش‌بینانه + rollback).
class PersistentShell extends StatefulWidget {
  const PersistentShell({super.key, required this.apiClient});

  final ApiClientInstance apiClient;

  @override
  State<PersistentShell> createState() => _PersistentShellState();
}

class _PersistentShellState extends State<PersistentShell>
    with WidgetsBindingObserver {
  static const Duration _refreshInterval = Duration(minutes: 3);

  int _currentIndex = 4; // خانه
  int _unreadUrgentCount = 0;
  bool _refreshing = false;
  Timer? _refreshTimer;
  bool _showingUrgentPopup = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshUnreadState();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) => _refreshUnreadState());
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
    }
  }

  /// تعداد خبرهای فوری خوانده‌نشده را از سرور می‌گیرد.
  /// در خطا مقدار قبلی حفظ می‌شود (بَج ناگهانی صفر نمی‌شود).
  Future<void> _refreshUnreadState() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final result = await ApiClient.instance.getUnreadUrgentNews();
      if (!mounted) return;
      if (result.count != _unreadUrgentCount) {
        setState(() => _unreadUrgentCount = result.count);
      }
    } finally {
      _refreshing = false;
    }
  }

  /// ثبت تأییدیه مطالعه برای اعلان‌های فوری؛ در صورت خطا بَج برمی‌گردد.
  Future<void> _markUrgentAsRead({bool force = false}) async {
    if (_unreadUrgentCount == 0 && !force) return;
    final previous = _unreadUrgentCount;
    if (previous > 0) setState(() => _unreadUrgentCount = 0);
    try {
      await ApiClient.instance.markUrgentNewsAsRead();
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
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
  }

  /// با لمس زنگوله، متن خبر روی تصویر پیوست و به‌صورت overlay نمایش داده می‌شود.
  Future<void> _showUrgentPopup() async {
    if (_showingUrgentPopup || !mounted) return;
    _showingUrgentPopup = true;
    try {
      Map<String, dynamic>? news;
      try {
        news = await ApiClient.instance.getActiveUrgentNews();
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('دریافت خبر فوری ممکن نشد. اتصال را بررسی کنید.')),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
                          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        Flexible(
                          child: SingleChildScrollView(
                            child: Text(
                              news!['body'].toString(),
                              textAlign: TextAlign.start,
                              style: const TextStyle(fontSize: 16, height: 1.8),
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
        ProfileScreen(apiClient: widget.apiClient),
        const PrincipalDashboardShell(),
        const HatefAboutScreen(),
        AnnouncementsTabScreen(apiClient: widget.apiClient),
        const HomeScreen(),
      ];

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    final safeIndex =
        _currentIndex < 0 || _currentIndex >= pages.length ? 4 : _currentIndex;

    return Scaffold(
      body: IndexedStack(index: safeIndex, children: pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: safeIndex,
        onTap: _onItemTapped,
        unreadUrgentCount: _unreadUrgentCount,
      ),
    );
  }
}
