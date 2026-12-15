import 'package:flutter/material.dart';
import '../services/api_client.dart';
import 'ticker.dart';

class SchoolHeader extends StatefulWidget implements PreferredSizeWidget {
  final String? title;
  final VoidCallback? onMenuTap;
  final VoidCallback? onSupportTap;
  final VoidCallback? onNotificationTap;
  final bool hasUnreadNotifications;

  const SchoolHeader({
    Key? key,
    this.title,
    this.onMenuTap,
    this.onSupportTap,
    this.onNotificationTap,
    this.hasUnreadNotifications = false,
  }) : super(key: key);

  static double get totalHeight => 90; // ارتفاع هدر تصویری تخته سیاه + نوار متحرک

  @override
  State<SchoolHeader> createState() => _SchoolHeaderState();

  @override
  Size get preferredSize => const Size.fromHeight(90);
}

class HeaderTickerBar extends StatelessWidget implements PreferredSizeWidget {
  const HeaderTickerBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Ticker(
      text: 'سامانه هوشمند هاتف - اطلاعیه‌های مهم و اخبار مدرسه',
      height: 36,
      backgroundColor: const Color(0xFF1E293B),
      foregroundColor: Colors.white,
      fontSize: 12,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(36);
}

class AppHeader extends SchoolHeader {
  const AppHeader({
    Key? key,
    String? title,
    VoidCallback? onMenuTap,
    VoidCallback? onSupportTap,
    VoidCallback? onNotificationTap,
    bool hasUnreadNotifications = false,
  }) : super(
          key: key,
          title: title,
          onMenuTap: onMenuTap,
          onSupportTap: onSupportTap,
          onNotificationTap: onNotificationTap,
          hasUnreadNotifications: hasUnreadNotifications,
        );
}

class _SchoolHeaderState extends State<SchoolHeader> {
  String _schoolName = '';

  @override
  void initState() {
    super.initState();
    _loadSchoolName();
  }

  /// نام مدرسه از پوستهٔ همان مستأجر (بر اساس کد شناسه) خوانده می‌شود.
  Future<void> _loadSchoolName() async {
    final String code = ApiClient.tenantId.trim();
    if (code.isEmpty) return;
    try {
      final dynamic data = await ApiClient.schoolSkin(code);
      if (!mounted || data is! Map) return;
      final dynamic theme = data['theme'];
      final Map themeMap = theme is Map ? theme : const {};
      final String name =
          (data['name'] ?? themeMap['title'] ?? '').toString().trim();
      if (name.isNotEmpty) {
        setState(() => _schoolName = name);
      }
    } catch (_) {
      // بی‌صدا: نام پیش‌فرض نمایش داده می‌شود.
    }
  }

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.of(context).padding.top;
    final double w = MediaQuery.of(context).size.width;

    return Container(
      height: 90,
      width: double.infinity,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/header_chalkboard.webp'),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      ),
      child: Stack(
        children: [
          // نام پویای مدرسه روی تخته (وسط) — رنگ و فونت بدون تغییر
          Positioned(
            left: 0,
            right: 0,
            top: topInset + 2,
            height: 48,
            child: Center(
              child: Container(
                width: w * 0.56,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0x002D3D38),
                      Color(0xFF2D3D38),
                      Color(0xFF2D3D38),
                      Color(0x002D3D38),
                    ],
                    stops: [0.0, 0.18, 0.82, 1.0],
                  ),
                ),
                child: Text(
                  _schoolName.isNotEmpty ? _schoolName : (widget.title ?? 'مدرسه هاتـف'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontFamily: 'serif',
                  ),
                ),
              ),
            ),
          ),
          // دکمه منوی همبرگر (راست) روی آیکون خود عکس
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: 78,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (widget.onMenuTap != null) {
                    widget.onMenuTap!();
                  } else {
                    try {
                      Scaffold.of(context).openDrawer();
                    } catch (e) {}
                  }
                },
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
