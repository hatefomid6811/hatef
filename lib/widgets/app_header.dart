import 'package:flutter/material.dart';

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

  static double get totalHeight => 90 + 36; // ارتفاع هدر تصویری تخته سیاه + نوار متحرک

  @override
  State<SchoolHeader> createState() => _SchoolHeaderState();

  @override
  Size get preferredSize => const Size.fromHeight(90 + 36);
}

class HeaderTickerBar extends StatelessWidget implements PreferredSizeWidget {
  const HeaderTickerBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      color: const Color(0xFF1E293B),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Icon(Icons.campaign, color: Colors.amber, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'سامانه هوشمند هاتف - اطلاعیه‌های مهم و اخبار مدرسه',
              style: const TextStyle(color: Colors.white, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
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
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // هدر دقیقاً منطبق بر عکس مرجع تخته سیاه چوبی
        Container(
          height: 90,
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/header_chalkboard.png'), // استفاده از تصویر مرجع شما
              fit: BoxFit.cover,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  // ۱. بخش چپ: لوگو / نشان مدرسه (روی تخته)
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 32,
                        height: 32,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.school,
                          size: 26,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  // ۲. بخش وسط: نام مدرسه (یا متن پویا)
                  Text(
                    widget.title ?? 'مدرسه هاتـف',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      fontFamily: 'serif',
                    ),
                  ),
                  const Spacer(),
                  // ۳. بخش راست: دکمه منوی همبرگر با قابلیت کلیک کامل و هدایت به Drawer
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        if (widget.onMenuTap != null) {
                          widget.onMenuTap!();
                        } else {
                          try {
                            Scaffold.of(context).openDrawer();
                          } catch (e) {
                            // Fallback
                          }
                        }
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Icon(
                          Icons.menu,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // نوار متحرک زیرنویس تلویزیونی سالم و سر جای خود
        const HeaderTickerBar(),
      ],
    );
  }
}
