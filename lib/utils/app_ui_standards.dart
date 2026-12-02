import 'package:flutter/material.dart';

/// استانداردهای مشترک رابط کاربری اپلیکیشن هاتف.
///
/// این کلاس فقط شامل مقادیر و ابزارهای عمومی UI است و به هیچ صفحه
/// یا سرویس اختصاصی پروژه وابستگی ندارد.
class AppUiStandards {
  AppUiStandards._();

  // فاصله‌ها
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;

  // شعاع کادرها
  static const double defaultRadius = 20.0;
  static const double cardRadius = 16.0;
  static const double tileRadius = 14.0;
  static const double controlBorderRadius = 12.0;

  // ابعاد عمومی
  static const double pageHorizontalPadding = 16.0;
  static const double minimumTouchTarget = 48.0;

  // زمان انیمیشن‌ها
  static const Duration fastAnimationDuration =
      Duration(milliseconds: 150);

  static const Duration normalAnimationDuration =
      Duration(milliseconds: 220);

  /// دکوریشن استاندارد کارت‌ها و کاشی‌ها.
  static BoxDecoration standardBoxDecoration({
    required BuildContext context,
    Color? backgroundColor,
    double borderWidth = 1.0,
    Color? borderColor,
    bool isPressed = false,
    double? radius,
  }) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    final Color defaultBorderColor = borderColor ??
        (isDark
            ? Colors.white.withOpacity(0.12)
            : Colors.black.withOpacity(0.08));

    final Color activeBorderColor = isPressed
        ? theme.colorScheme.primary.withOpacity(0.60)
        : defaultBorderColor;

    return BoxDecoration(
      color: backgroundColor ?? theme.cardColor,
      borderRadius: BorderRadius.circular(radius ?? cardRadius),
      border: Border.all(
        color: activeBorderColor,
        width: isPressed ? borderWidth * 1.2 : borderWidth,
      ),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: isDark
              ? Colors.black.withOpacity(0.30)
              : Colors.black.withOpacity(isPressed ? 0.03 : 0.06),
          blurRadius: isPressed ? 4.0 : 8.0,
          spreadRadius: 0,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  /// دکوریشن استاندارد دیالوگ‌ها و پاپ‌آپ‌ها.
  static BoxDecoration popupBoxDecoration(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return BoxDecoration(
      color: theme.dialogBackgroundColor,
      borderRadius: BorderRadius.circular(defaultRadius),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: Colors.black.withOpacity(0.25),
          blurRadius: 24.0,
          spreadRadius: 2.0,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  /// سایهٔ انتخاب برای کنترل‌های انتخاب‌شده.
  static List<BoxShadow> selectionGlow(Color color) {
    return <BoxShadow>[
      BoxShadow(
        color: color.withOpacity(0.22),
        blurRadius: 8.0,
        spreadRadius: 0,
        offset: const Offset(0, 2),
      ),
    ];
  }
  /// دکوریشن کارت بر اساس تم فعلی (میان‌بر برای صفحاتی که فقط ThemeData دارند).
  static BoxDecoration cardDecoration(ThemeData theme) {
    final bool isDark = theme.brightness == Brightness.dark;
    return BoxDecoration(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(cardRadius),
      border: Border.all(
        color: isDark
            ? Colors.white.withOpacity(0.12)
            : Colors.black.withOpacity(0.08),
      ),
    );
  }

  /// دکوریشن استاندارد فیلدهای ورودی.
  static InputDecoration inputDecoration(
    String label, {
    IconData? icon,
    String? hint,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(controlBorderRadius),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: space12,
        vertical: space12,
      ),
    );
  }
}

/// ابزار مشترک رعایت تنظیمات کاهش حرکت کاربر.
class ReducedMotionHelper {
  ReducedMotionHelper._();

  /// تشخیص فعال‌بودن کاهش حرکت یا ناوبری دسترس‌پذیر.
  static bool shouldReduceMotion(BuildContext context) {
    final MediaQueryData? mediaQuery = MediaQuery.maybeOf(context);

    if (mediaQuery == null) {
      return false;
    }

    return mediaQuery.disableAnimations ||
        mediaQuery.accessibleNavigation;
  }

  /// در حالت کاهش حرکت، مدت انیمیشن صفر می‌شود.
  static Duration getSafeDuration(
    BuildContext context,
    Duration normalDuration,
  ) {
    return shouldReduceMotion(context)
        ? Duration.zero
        : normalDuration;
  }
}

/// پالت رنگ مشترک هاتف.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF2EA8FF);
  static const Color success = Color(0xFF00C853);
  static const Color error = Color(0xFFE53935);
  static const Color warning = Color(0xFFFFA000);
  static const Color surface = Color(0xFF0B0B0B);
}

/// سبک‌های متنی مشترک هاتف.
class AppTextStyles {
  AppTextStyles._();

  static const TextStyle titleMedium = TextStyle(
    fontSize: 16.0,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle bodyMedium = TextStyle(fontSize: 14.0);
}
