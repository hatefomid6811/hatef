import 'package:flutter/material.dart';

import 'app_header.dart';

/// مسیریابی درون‌پوسته‌ای هاتف.
///
/// مشکل اصلی نسخهٔ قبل: صفحه‌های فرعی با `Navigator.push` روی کل برنامه باز
/// می‌شدند و در نتیجه هدر ثابت و نوار پایین پنج‌تبی از دست می‌رفت.
///
/// راه‌حل: یک پشتهٔ سبک درون خود [PersistentShell]. هر صفحهٔ فرعی با
/// `ShellRouter.push(context, page)` به این پشته اضافه می‌شود و پوسته آن را
/// در بدنهٔ خود رندر می‌کند؛ بنابراین هدر، بنر و نوار پایین همیشه سر جای
/// خودشان می‌مانند و دکمهٔ بازگشت هم به‌درستی کار می‌کند.
///
/// اگر صفحه‌ای خارج از پوسته (مثلاً پیش از ورود) این متد را صدا بزند،
/// به‌صورت خودکار به `Navigator.push` معمولی برمی‌گردیم تا هیچ‌گاه
/// ناوبری از کار نیفتد.
class ShellRouter {
  ShellRouter._();

  static final ValueNotifier<List<Widget>> stack =
      ValueNotifier<List<Widget>>(<Widget>[]);

  /// آیا صفحه‌ای روی پشتهٔ درون‌پوسته‌ای باز است؟
  static bool get canPop => stack.value.isNotEmpty;

  /// باز کردن صفحهٔ فرعی داخل پوسته.
  static void push(BuildContext context, Widget page) {
    final scope = context.findAncestorWidgetOfExactType<ShellScope>();
    if (scope == null) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
      return;
    }
    stack.value = <Widget>[...stack.value, page];
  }

  /// آیا این ویجت داخل پوستهٔ اصلی رندر می‌شود؟
  ///
  /// صفحه‌های ماژول‌ها خودشان `Scaffold` دارند؛ اگر داخل پوسته باز شوند،
  /// نباید هدر خودشان را دوباره بسازند (وگرنه دو هدر پشت هم دیده می‌شود).
  static bool insideShell(BuildContext context) =>
      context.findAncestorWidgetOfExactType<ShellScope>() != null;

  /// هدر صفحهٔ فرعی: داخل پوسته `null` (هدر پوسته کافی است)، بیرون از آن
  /// هدر کامل [SchoolHeader].
  static PreferredSizeWidget? subpageAppBar(
    BuildContext context,
    String title,
  ) {
    if (insideShell(context)) return null;
    return SchoolHeader(title: title);
  }

  /// رنگ پس‌زمینهٔ صفحه‌های فرعی.
  ///
  /// داخل پوسته `null` برمی‌گرداند تا پس‌زمینهٔ ثابت سراسری دیده شود؛
  /// بیرون از پوسته همان رنگ روشن/تیرهٔ استاندارد را می‌دهد.
  static Color? pageBackground(BuildContext context, ThemeData theme) {
    if (insideShell(context)) return null;
    return theme.brightness == Brightness.dark
        ? theme.scaffoldBackgroundColor
        : const Color(0xFFF5F6F8);
  }

  /// بستن آخرین صفحهٔ فرعی.
  static void pop() {
    if (stack.value.isEmpty) return;
    stack.value = stack.value.sublist(0, stack.value.length - 1);
  }

  /// پاک‌کردن کل پشته (مثلاً هنگام خروج از حساب).
  static void clear() {
    if (stack.value.isEmpty) return;
    stack.value = <Widget>[];
  }
}

/// نشانگر وجود پوسته در درخت ویجت‌ها.
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required super.child});

  static ShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>();

  @override
  bool updateShouldNotify(ShellScope oldWidget) => false;
}
