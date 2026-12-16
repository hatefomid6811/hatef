import 'package:flutter/material.dart';

/// نوار پایین برنامهٔ هاتف.
///
/// تب «خبر فوری» (اندیس [urgentNewsIndex]) وقتی [unreadUrgentCount] بزرگ‌تر از
/// صفر باشد، بَج قرمز شمارنده‌دار می‌گیرد و آیکونش به‌آرامی «می‌تپد».
/// تپش فقط وقتی روشن است که واقعاً خبر خوانده‌نشده وجود داشته باشد؛ بنابراین
/// نه باتری مصرف می‌کند و نه `pumpAndSettle` در تست‌ها را قفل می‌کند.
class AppBottomNav extends StatefulWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadUrgentCount = 0,
  });

  /// ترتیب تب‌ها در این ویجت: 0=پروفایل، 1=داشبورد، 2=هاتف، 3=خبر فوری، 4=خانه.
  static const int itemCount = 5;
  static const int urgentNewsIndex = 3;

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// تعداد خبرهای فوری خوانده‌نشده؛ صفر یعنی بدون بَج و بدون تپش.
  final int unreadUrgentCount;

  @override
  State<AppBottomNav> createState() => _AppBottomNavState();
}

class _AppBottomNavState extends State<AppBottomNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseScale = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // اگر کاربر در تنظیمات سیستم «کاهش انیمیشن» را روشن کرده باشد، تپش
    // اجرا نمی‌شود؛ بَج قرمز سر جایش می‌ماند.
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant AppBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unreadUrgentCount != widget.unreadUrgentCount) {
      _syncPulse();
    }
  }

  /// تنها منبع حقیقت برای روشن/خاموش کردن تپش.
  void _syncPulse() {
    final shouldAnimate = widget.unreadUrgentCount > 0 && !_reduceMotion;
    if (shouldAnimate) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else if (_pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  int get _safeIndex {
    final raw = widget.currentIndex;
    if (raw < 0 || raw >= AppBottomNav.itemCount) return 0;
    return raw;
  }

  // رنگ آیکون‌ها را خودِ BottomNavigationBar از selected/unselectedItemColor
  // اعمال می‌کند؛ رنگ دستی باعث نادیده گرفتن تم می‌شود.
  Widget _icon(IconData icon) => Icon(icon);

  /// آیکون تب خبر فوری: در حالت خوانده‌نشده تپش + بَج قرمز.
  Widget _urgentIcon({required bool selected}) {
    final icon = _icon(selected ? Icons.flash_on : Icons.flash_on_outlined);
    final count = widget.unreadUrgentCount;
    if (count <= 0) return icon;

    final badgeText = count > 99 ? '99+' : '$count';
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: 'خبر فوری، $count مورد خوانده‌نشده',
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          ExcludeSemantics(
            child: AnimatedBuilder(
              animation: _pulseScale,
              child: icon,
              builder: (context, child) => Transform.scale(
                scale: _reduceMotion ? 1.0 : _pulseScale.value,
                child: child,
              ),
            ),
          ),
          Positioned(
            top: -6,
            right: -10,
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: BoxDecoration(
                  color: scheme.error,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: scheme.surface, width: 1.5),
                ),
                child: Text(
                  badgeText,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: scheme.onError,
                    fontSize: 10,
                    height: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: _safeIndex,
      type: BottomNavigationBarType.fixed,
      // شفاف تا تصویر پس‌زمینهٔ سراسری از پشت نوار پایین هم دیده شود.
      backgroundColor: Colors.transparent,
      elevation: 0,
      selectedItemColor: Theme.of(context).colorScheme.primary,
      unselectedItemColor: Colors.grey,
      onTap: widget.onTap,
      items: [
        BottomNavigationBarItem(
          icon: _icon(Icons.person_outline),
          activeIcon: _icon(Icons.person),
          label: 'پروفایل',
        ),
        BottomNavigationBarItem(
          icon: _icon(Icons.dashboard_outlined),
          activeIcon: _icon(Icons.dashboard),
          label: 'داشبورد',
        ),
        BottomNavigationBarItem(
          icon: _icon(Icons.info_outline),
          activeIcon: _icon(Icons.info),
          label: 'هاتف',
        ),
        BottomNavigationBarItem(
          icon: _urgentIcon(selected: false),
          activeIcon: _urgentIcon(selected: true),
          label: 'خبر فوری',
        ),
        BottomNavigationBarItem(
          icon: _icon(Icons.home_outlined),
          activeIcon: _icon(Icons.home),
          label: 'خانه',
        ),
      ],
    );
  }
}
