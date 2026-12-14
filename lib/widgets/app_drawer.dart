import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';

import '../screens/login_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/subscription_tariffs_screen.dart';
import '../screens/terms_and_conditions_screen.dart';
import '../services/api_client.dart';
import '../widgets/guide_bottom_sheet.dart';
import '../widgets/school_switcher_widget.dart';
import '../widgets/shell_router.dart';
import '../modules/support/support_screen.dart';

/// منوی همبرگری هاتف — هشت آیتم مطابق اسپک تأییدشده.
///
/// ۱) مدیریت مدارس من   ۲) اشتراک و وضعیت مالی   ۳) قوانین و مقررات
/// ۴) راهنمای استفاده   ۵) اشتراک‌گذاری اپلیکیشن ۶) تنظیمات سیستم
/// ۷) پشتیبانی و تیکت‌ها ۸) خروج از حساب کاربری
///
/// آیتم ۲ فقط برای نقش‌های مدیریتی مدرسه (مدیر/مدیرکل) نمایش داده می‌شود.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.userRole});

  /// نقش خام کاربر از بک‌اند (principal / manager / staff / student / parent).
  final String userRole;

  /// نقش‌های دارای دسترسی به بخش اشتراک و وضعیت مالی.
  static const Set<String> _billingRoles = {
    'principal',
    'manager',
    'admin',
    'school_admin',
    'modir',
    'tenant_manager',
  };

  bool get _canSeeBilling =>
      _billingRoles.contains(userRole.trim().toLowerCase());

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).pop(); // بستن منوی کناری
    ShellRouter.push(context, page);
  }

  Future<void> _openSchoolSwitcher(BuildContext context) async {
    Navigator.of(context).pop();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 8,
              bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'مدیریت مدارس من',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                SchoolSwitcherWidget(
                  onSwitched: (result) {
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'مدرسهٔ فعال تغییر کرد: '
                          '${result['school_name'] ?? result['name'] ?? ''}',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _shareApp(BuildContext context) async {
    Navigator.of(context).pop();
    const text = 'اپلیکیشن هاتف — سامانهٔ هوشمند مدیریت مدرسه\n'
        'https://hatefap.ir';
    try {
      await Share.share(text);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اشتراک‌گذاری در این دستگاه ممکن نشد.')),
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    Navigator.of(context).pop();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('خروج از حساب کاربری'),
          content: const Text(
            'آیا مایلید از حساب کاربری خود خارج شوید؟ برای ورود مجدد به '
            'شمارهٔ موبایل و رمز یک‌بارمصرف نیاز دارید.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('خروج'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ApiClient.clearSession();
      await const FlutterSecureStorage().delete(key: 'user_role');
    } catch (_) {
      // حتی با خطای پاک‌سازی، کاربر به صفحهٔ ورود هدایت می‌شود.
    }
    ShellRouter.clear();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            children: [
              _DrawerHeader(theme: theme),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    _item(
                      context,
                      icon: Icons.apartment_outlined,
                      title: 'مدیریت مدارس من',
                      onTap: () => _openSchoolSwitcher(context),
                    ),
                    if (_canSeeBilling)
                      _item(
                        context,
                        icon: Icons.receipt_long_outlined,
                        title: 'اشتراک و وضعیت مالی',
                        onTap: () => _open(
                          context,
                          const SubscriptionTariffsScreen(),
                        ),
                      ),
                    _item(
                      context,
                      icon: Icons.gavel_outlined,
                      title: 'قوانین و مقررات',
                      onTap: () => _open(
                        context,
                        const TermsAndConditionsScreen(),
                      ),
                    ),
                    _item(
                      context,
                      icon: Icons.menu_book_outlined,
                      title: 'راهنمای استفاده',
                      onTap: () {
                        Navigator.of(context).pop();
                        showGuideBottomSheet(context);
                      },
                    ),
                    _item(
                      context,
                      icon: Icons.share_outlined,
                      title: 'اشتراک‌گذاری اپلیکیشن',
                      onTap: () => _shareApp(context),
                    ),
                    _item(
                      context,
                      icon: Icons.settings_outlined,
                      title: 'تنظیمات سیستم',
                      onTap: () => _open(context, const SettingsScreen()),
                    ),
                    _item(
                      context,
                      icon: Icons.support_agent_outlined,
                      title: 'پشتیبانی و تیکت‌ها',
                      onTap: () => _open(context, const SupportScreen()),
                    ),
                    const Divider(height: 24),
                    _item(
                      context,
                      icon: Icons.logout,
                      title: 'خروج از حساب کاربری',
                      color: theme.colorScheme.error,
                      onTap: () => _logout(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'هاتف — نسخهٔ ۱٫۱٫۰',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.55),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final effective = color ?? theme.colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                Icon(icon, color: effective, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: effective,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_back_ios_new,
                  color: effective.withOpacity(0.45),
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 190,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/hatef_menu_spiral.jpg'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.05),
              Colors.black.withOpacity(0.45),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'سامانهٔ هوشمند هاتف',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'مدیریت یکپارچهٔ مدرسه',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.white.withOpacity(0.9),
                shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
