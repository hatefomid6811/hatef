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

  static double get totalHeight => kToolbarHeight;

  @override
  State<SchoolHeader> createState() => _SchoolHeaderState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class HeaderTickerBar extends StatelessWidget implements PreferredSizeWidget {
  const HeaderTickerBar({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }

  @override
  Size get preferredSize => Size.zero;
}

// Alias for backward compatibility in older modules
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fg = isDark ? Colors.white : const Color(0xFF1E293B);
    final grayBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);

    return AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: fg,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 8,
      automaticallyImplyLeading: false,
      leadingWidth: 60,
      leading: _menuButton(fg),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: _logo(),
        ),
      ],
      flexibleSpace: Container(
        decoration: BoxDecoration(
          color: grayBg,
          border: Border(
            bottom: BorderSide(
              color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title ?? 'دبیرستان نمونه دولتی',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: fg,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'سامانه هوشمند هاتف',
                  style: TextStyle(
                    fontSize: 11,
                    color: fg.withOpacity(0.7),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (widget.onSupportTap != null)
            IconButton(
              icon: const Icon(Icons.support_agent_outlined, size: 22),
              onPressed: widget.onSupportTap,
              tooltip: 'پشتیبانی',
            ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined, size: 22),
                onPressed: widget.onNotificationTap,
                tooltip: 'اعلان‌ها',
              ),
              if (widget.hasUnreadNotifications)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _logo() {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFF3B82F6).withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Image.asset(
          'assets/images/logo.png',
          width: 24,
          height: 24,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.school,
            size: 20,
            color: Color(0xFF3B82F6),
          ),
        ),
      ),
    );
  }

  Widget _menuButton(Color fg) {
    return IconButton(
      icon: Icon(Icons.menu, color: fg),
      onPressed: widget.onMenuTap,
      tooltip: 'منو',
    );
  }
}
