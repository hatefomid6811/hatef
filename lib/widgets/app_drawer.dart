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

/// منوی همبرگری هاتف — طرح «کاغذ فنری» روی پس‌زمینهٔ پاستیلی.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.userRole});

  final String userRole;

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
    Navigator.of(context).pop();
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
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.88,
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(
          children: [
            const Positioned.fill(child: _PastelBackdrop()),
            SafeArea(
              child: Column(
                children: [
                  const _DrawerHeader(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                      children: [
                        _PaperItem(
                          icon: Icons.grid_view_rounded,
                          title: 'مدیریت مدارس من',
                          color: const Color(0xFF0E9F8E),
                          onTap: () => _openSchoolSwitcher(context),
                        ),
                        if (_canSeeBilling)
                          _PaperItem(
                            icon: Icons.receipt_long_rounded,
                            title: 'اشتراک و وضعیت مالی',
                            color: const Color(0xFFB4530A),
                            onTap: () => _open(
                              context,
                              const SubscriptionTariffsScreen(),
                            ),
                          ),
                        _PaperItem(
                          icon: Icons.gavel_rounded,
                          title: 'قوانین و مقررات',
                          color: const Color(0xFFB4530A),
                          onTap: () => _open(
                            context,
                            const TermsAndConditionsScreen(),
                          ),
                        ),
                        _PaperItem(
                          icon: Icons.menu_rounded,
                          title: 'راهنمای استفاده',
                          color: const Color(0xFF2563EB),
                          onTap: () {
                            Navigator.of(context).pop();
                            showGuideBottomSheet(context);
                          },
                        ),
                        _PaperItem(
                          icon: Icons.share_rounded,
                          title: 'اشتراک‌گذاری اپلیکیشن',
                          color: const Color(0xFFBE1250),
                          onTap: () => _shareApp(context),
                        ),
                        _PaperItem(
                          icon: Icons.settings_rounded,
                          title: 'تنظیمات سیستم',
                          color: const Color(0xFF7C3AED),
                          onTap: () => _open(context, const SettingsScreen()),
                        ),
                        _PaperItem(
                          icon: Icons.support_agent_rounded,
                          title: 'پشتیبانی و تیکت‌ها',
                          color: const Color(0xFF0F766E),
                          onTap: () => _open(context, const SupportScreen()),
                        ),
                        _PaperItem(
                          icon: Icons.logout_rounded,
                          title: 'خروج از حساب کاربری',
                          color: const Color(0xFFDC2626),
                          titleColor: const Color(0xFFDC2626),
                          onTap: () => _logout(context),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'هاتف - نسخهٔ ۱/۱/۰',
                      style: TextStyle(
                        fontSize: 12,
                        color: const Color(0xFF5A2340).withOpacity(0.55),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// پس‌زمینهٔ پاستیلی با لکه‌های رنگی محو و نقطه‌های تزئینی.
class _PastelBackdrop extends StatelessWidget {
  const _PastelBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDF2F3), Color(0xFFFBF7EC), Color(0xFFF2F8F0)],
        ),
      ),
      child: Stack(
        children: const [
          _Blob(top: -60, left: -40, size: 240, color: Color(0xFFFFD6E0)),
          _Blob(top: 150, left: 130, size: 250, color: Color(0xFFFFF0B0)),
          _Blob(top: 400, left: -70, size: 250, color: Color(0xFFCBEBD6)),
          _Blob(top: 620, left: 100, size: 230, color: Color(0xFFFFE6C0)),
          _Dot(top: 90, left: 40, color: Color(0xFF0E9F8E)),
          _Dot(top: 210, left: 300, color: Color(0xFF2563EB)),
          _Dot(top: 330, left: 60, color: Color(0xFF7C3AED)),
          _Dot(top: 470, left: 250, color: Color(0xFFBE1250)),
          _Dot(top: 600, left: 120, color: Color(0xFFB4530A)),
          _Dot(top: 700, left: 290, color: Color(0xFF0F766E)),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.top,
    required this.left,
    required this.size,
    required this.color,
  });

  final double top;
  final double left;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withOpacity(0.85), color.withOpacity(0.0)],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.top, required this.left, required this.color});

  final double top;
  final double left;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
cd "$HOME/Desktop/HatefNDB2036/hatef_mobile" || exit 1
mkdir -p backup/fix3
cp -f lib/widgets/app_drawer.dart lib/widgets/app_header.dart pubspec.yaml backup/fix3/ 2>/dev/null

# ۱) برگرداندن لوگوی هدر به حالت اول
sed -i 's#assets/images/hatef_logo_new.jpg#assets/images/school_logo.png#g' lib/widgets/app_header.dart

# ۲) ساخت لوگوی بدون پس‌زمینه برای منو + آیکون اپ
if command -v python >/dev/null 2>&1; then PY=python; elif command -v python3 >/dev/null 2>&1; then PY=python3; else PY=; fi
if [ -n "$PY" ]; then
$PY - <<'PY'
import os
from PIL import Image, ImageDraw
src = os.path.expanduser('~/Desktop/hatef_logo_nokhodi_centered.jpg')
im = Image.open(src).convert('RGBA')
tmp = im.convert('RGB')
for xy in [(0,0),(tmp.width-1,0),(0,tmp.height-1),(tmp.width-1,tmp.height-1)]:
    ImageDraw.floodfill(tmp, xy, (255,0,255), thresh=45)
px, p2 = tmp.load(), im.load()
for y in range(tmp.height):
    for x in range(tmp.width):
        if px[x,y] == (255,0,255):
            p2[x,y] = (0,0,0,0)
im.save('assets/images/hatef_logo_cloud.png')
print('LOGO TRANSPARENT OK')

base = Image.open(src).convert('RGB')
w,h = base.size
side = w
cx, cy = w//2, int(h*0.47)
l = max(0, cx-side//2); t = max(0, cy-side//2)
sq = base.crop((l,t,l+side,t+side))
for d,s in {'mipmap-mdpi':48,'mipmap-hdpi':72,'mipmap-xhdpi':96,'mipmap-xxhdpi':144,'mipmap-xxxhdpi':192}.items():
    p = 'android/app/src/main/res/'+d
    if os.path.isdir(p):
        sq.resize((s,s), Image.LANCZOS).save(p+'/ic_launcher.png')
        print('icon', d, s)
print('APP ICON OK')
PY
else
  echo "PIL نصب نیست: pip install pillow"
fi

# ۳) افزودن لوگوی منو به pubspec
grep -q "hatef_logo_cloud.png" pubspec.yaml || sed -i 's#^\( *\)- assets/images/hatef_menu_spiral.jpg#\1- assets/images/hatef_menu_spiral.jpg\n\1- assets/images/hatef_logo_cloud.png#' pubspec.yaml

# ۴) بازنویسی کامل منو
cat > lib/widgets/app_drawer.dart <<'DART'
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

/// منوی همبرگری هاتف — طرح «کاغذ فنری» روی پس‌زمینهٔ پاستیلی.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.userRole});

  final String userRole;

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
    Navigator.of(context).pop();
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

cd "$HOME/Desktop/HatefNDB2036/hatef_mobile" || exit 1
mkdir -p backup/fix3
cp -f lib/widgets/app_drawer.dart lib/widgets/app_header.dart pubspec.yaml backup/fix3/ 2>/dev/null

# ۱) برگرداندن لوگوی هدر به حالت اول
sed -i 's#assets/images/hatef_logo_new.jpg#assets/images/school_logo.png#g' lib/widgets/app_header.dart

# ۲) ساخت لوگوی بدون پس‌زمینه برای منو + آیکون اپ
if command -v python >/dev/null 2>&1; then PY=python; elif command -v python3 >/dev/null 2>&1; then PY=python3; else PY=; fi
if [ -n "$PY" ]; then
$PY - <<'PY'
import os
from PIL import Image, ImageDraw
src = os.path.expanduser('~/Desktop/hatef_logo_nokhodi_centered.jpg')
im = Image.open(src).convert('RGBA')
tmp = im.convert('RGB')
for xy in [(0,0),(tmp.width-1,0),(0,tmp.height-1),(tmp.width-1,tmp.height-1)]:
    ImageDraw.floodfill(tmp, xy, (255,0,255), thresh=45)
px, p2 = tmp.load(), im.load()
for y in range(tmp.height):
    for x in range(tmp.width):
        if px[x,y] == (255,0,255):
            p2[x,y] = (0,0,0,0)
im.save('assets/images/hatef_logo_cloud.png')
print('LOGO TRANSPARENT OK')

base = Image.open(src).convert('RGB')
w,h = base.size
side = w
cx, cy = w//2, int(h*0.47)
l = max(0, cx-side//2); t = max(0, cy-side//2)
sq = base.crop((l,t,l+side,t+side))
for d,s in {'mipmap-mdpi':48,'mipmap-hdpi':72,'mipmap-xhdpi':96,'mipmap-xxhdpi':144,'mipmap-xxxhdpi':192}.items():
    p = 'android/app/src/main/res/'+d
    if os.path.isdir(p):
        sq.resize((s,s), Image.LANCZOS).save(p+'/ic_launcher.png')
        print('icon', d, s)
print('APP ICON OK')
PY
else
  echo "PIL نصب نیست: pip install pillow"
fi

# ۳) افزودن لوگوی منو به pubspec
grep -q "hatef_logo_cloud.png" pubspec.yaml || sed -i 's#^\( *\)- assets/images/hatef_menu_spiral.jpg#\1- assets/images/hatef_menu_spiral.jpg\n\1- assets/images/hatef_logo_cloud.png#' pubspec.yaml

# ۴) بازنویسی کامل منو
cat > lib/widgets/app_drawer.dart <<'DART'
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

/// منوی همبرگری هاتف — طرح «کاغذ فنری» روی پس‌زمینهٔ پاستیلی.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.userRole});

  final String userRole;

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
    Navigator.of(context).pop();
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
    return Drawer(
      width: MediaQuery.of(context).size.width * 0.88,
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(
          children: [
            const Positioned.fill(child: _PastelBackdrop()),
            SafeArea(
              child: Column(
                children: [
                  const _DrawerHeader(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                      children: [
                        _PaperItem(
                          icon: Icons.grid_view_rounded,
                          title: 'مدیریت مدارس من',
                          color: const Color(0xFF0E9F8E),
                          onTap: () => _openSchoolSwitcher(context),
                        ),
                        if (_canSeeBilling)
                          _PaperItem(
                            icon: Icons.receipt_long_rounded,
                            title: 'اشتراک و وضعیت مالی',
                            color: const Color(0xFFB4530A),
                            onTap: () => _open(
                              context,
                              const SubscriptionTariffsScreen(),
                            ),
                          ),
                        _PaperItem(
                          icon: Icons.gavel_rounded,
                          title: 'قوانین و مقررات',
                          color: const Color(0xFFB4530A),
                          onTap: () => _open(
                            context,
                            const TermsAndConditionsScreen(),
                          ),
                        ),
                        _PaperItem(
                          icon: Icons.menu_rounded,
                          title: 'راهنمای استفاده',
                          color: const Color(0xFF2563EB),
                          onTap: () {
                            Navigator.of(context).pop();
                            showGuideBottomSheet(context);
                          },
                        ),
                        _PaperItem(
                          icon: Icons.share_rounded,
                          title: 'اشتراک‌گذاری اپلیکیشن',
                          color: const Color(0xFFBE1250),
                          onTap: () => _shareApp(context),
                        ),
                        _PaperItem(
                          icon: Icons.settings_rounded,
                          title: 'تنظیمات سیستم',
                          color: const Color(0xFF7C3AED),
                          onTap: () => _open(context, const SettingsScreen()),
                        ),
                        _PaperItem(
                          icon: Icons.support_agent_rounded,
                          title: 'پشتیبانی و تیکت‌ها',
                          color: const Color(0xFF0F766E),
                          onTap: () => _open(context, const SupportScreen()),
                        ),
                        _PaperItem(
                          icon: Icons.logout_rounded,
                          title: 'خروج از حساب کاربری',
                          color: const Color(0xFFDC2626),
                          titleColor: const Color(0xFFDC2626),
                          onTap: () => _logout(context),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      'هاتف - نسخهٔ ۱/۱/۰',
                      style: TextStyle(
                        fontSize: 12,
                        color: const Color(0xFF5A2340).withOpacity(0.55),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// پس‌زمینهٔ پاستیلی با لکه‌های رنگی محو و نقطه‌های تزئینی.
class _PastelBackdrop extends StatelessWidget {
  const _PastelBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDF2F3), Color(0xFFFBF7EC), Color(0xFFF2F8F0)],
        ),
      ),
      child: Stack(
        children: const [
          _Blob(top: -60, left: -40, size: 240, color: Color(0xFFFFD6E0)),
          _Blob(top: 150, left: 130, size: 250, color: Color(0xFFFFF0B0)),
          _Blob(top: 400, left: -70, size: 250, color: Color(0xFFCBEBD6)),
          _Blob(top: 620, left: 100, size: 230, color: Color(0xFFFFE6C0)),
          _Dot(top: 90, left: 40, color: Color(0xFF0E9F8E)),
          _Dot(top: 210, left: 300, color: Color(0xFF2563EB)),
          _Dot(top: 330, left: 60, color: Color(0xFF7C3AED)),
          _Dot(top: 470, left: 250, color: Color(0xFFBE1250)),
          _Dot(top: 600, left: 120, color: Color(0xFFB4530A)),
          _Dot(top: 700, left: 290, color: Color(0xFF0F766E)),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.top,
    required this.left,
    required this.size,
    required this.color,
  });

  final double top;
  final double left;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withOpacity(0.85), color.withOpacity(0.0)],
          ),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.top, required this.left, required this.color});

  final double top;
  final double left;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

/// سربرگ: لوگو داخل ابر سفید + عنوان سامانه.
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Column(
        children: [
          Container(
            width: 158,
            height: 112,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(56),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Image.asset(
                'assets/images/hatef_logo_cloud.png',
                height: 92,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Image.asset(
                  'assets/images/school_logo.png',
                  height: 70,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'سامانهٔ هوشمند هاتف',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Color(0xFF5A2340),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'مدیریت یکپارچهٔ مدرسه',
            style: TextStyle(fontSize: 13, color: Color(0xFF8A4A6B)),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/// کارت کاغذ خط‌دار با فنر مارپیچ در لبهٔ چپ.
class _PaperItem extends StatelessWidget {
  const _PaperItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final Color color;
  final Color? titleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.white,
            elevation: 3,
            shadowColor: Colors.black.withOpacity(0.18),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: CustomPaint(
                painter: const _RuledPaperPainter(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(34, 13, 14, 13),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: Colors.white, size: 21),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: titleColor ?? const Color(0xFF2B2B2B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 4,
            top: 6,
            bottom: 6,
            child: const _SpiralRings(),
          ),
        ],
      ),
    );
  }
}

class _SpiralRings extends StatelessWidget {
  const _SpiralRings();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(
        4,
        (_) => Container(
          width: 26,
          height: 11,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF9AA3B2), width: 2.4),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}

class _RuledPaperPainter extends CustomPainter {
  const _RuledPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE6E9EF)
      ..strokeWidth = 1;
    for (double y = 18; y < size.height; y += 20) {
      canvas.drawLine(Offset(12, y), Offset(size.width - 12, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RuledPaperPainter oldDelegate) => false;
}
