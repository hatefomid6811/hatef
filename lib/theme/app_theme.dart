import 'package:flutter/material.dart';

/// Base colors for the Hatef app.
class AppColors {
  static const primary = Color(0xFF1E3A8A);
  static const accent = Color(0xFFF59E0B);
  static const textMain = Color(0xFF1F2937);
  static const textMuted = Color(0xFF6B7280);
  static const bg = Color(0xFFF8FAFC);
  static const surface = Colors.white;
  static const border = Color(0xFFE5E7EB);
}

/// Type scale: 6 sizes, 3 weights.
class AppText {
  static const String family = 'Vazirmatn';

  static const display = TextStyle(
    fontFamily: family,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.5,
    color: AppColors.textMain,
  );

  static const headline = TextStyle(
    fontFamily: family,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.5,
    color: AppColors.textMain,
  );

  static const title = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.6,
    color: AppColors.textMain,
  );

  static const body = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.8,
    color: AppColors.textMain,
  );

  static const small = TextStyle(
    fontFamily: family,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.8,
    color: AppColors.textMuted,
  );

  static const label = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: AppColors.textMuted,
  );
}

ThemeData buildHatefTheme({Color? seed}) {
  final primary = seed ?? AppColors.primary;
  final scheme = ColorScheme.fromSeed(seedColor: primary);

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: AppText.family,
    textTheme: const TextTheme(
      displayLarge: AppText.display,
      displayMedium: AppText.display,
      headlineSmall: AppText.headline,
      titleLarge: AppText.title,
      titleMedium: AppText.title,
      bodyLarge: AppText.body,
      bodyMedium: AppText.body,
      bodySmall: AppText.small,
      labelLarge: AppText.title,
      labelMedium: AppText.label,
      labelSmall: AppText.label,
    ),
    appBarTheme: const AppBarTheme(
      titleTextStyle: AppText.headline,
      centerTitle: true,
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textMain,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        textStyle: AppText.title,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        textStyle: AppText.label,
      ),
    ),
    chipTheme: ChipThemeData(
      labelStyle: AppText.label,
      backgroundColor: AppColors.bg,
      selectedColor: primary,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textMuted,
      selectedLabelStyle: AppText.label,
      unselectedLabelStyle: AppText.label,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
  );
}
