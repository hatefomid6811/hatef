import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_client.dart';

/// نگه‌دارندهٔ پوستهٔ مدرسه و حالت روشن/تاریک.
///
/// - پوسته (رنگ اصلی، لوگو، نام) از API مدرسه خوانده و در SharedPreferences
///   ذخیره می‌شود.
/// - حالت نمایش (سیستم / روشن / تاریک) هم در همان حافظه ذخیره می‌شود تا
///   انتخاب کاربر پس از بستن برنامه باقی بماند.
class ThemeProvider with ChangeNotifier {
  static const String _kSkin = 'school_skin';
  static const String _kThemeMode = 'theme_mode';

  Map<String, dynamic> _skin = <String, dynamic>{};
  bool _isLoading = false;
  ThemeMode _themeMode = ThemeMode.light;

  Map<String, dynamic> get skin => _skin;
  bool get isLoading => _isLoading;
  ThemeMode get themeMode => _themeMode;

  /// بازیابی تنظیمات ذخیره‌شده هنگام اجرای برنامه.
  Future<void> restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawMode = prefs.getString(_kThemeMode);
      if (rawMode != null) {
        _themeMode = ThemeMode.values.firstWhere(
          (m) => m.name == rawMode,
          orElse: () => ThemeMode.light,
        );
        notifyListeners();
      }
    } catch (_) {
      // تنظیمات پیش‌فرض کافی است.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeMode, mode.name);
    } catch (_) {
      // ذخیره‌نشدن تنظیمات، نمایش را متوقف نمی‌کند.
    }
  }

  Future<void> loadSchoolSkin(String schoolCode) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await ApiClient.instance.schoolSkin(schoolCode);
      if (response != null && response is Map) {
        _skin = Map<String, dynamic>.from(response);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kSkin, _skin.toString());
      }
    } catch (_) {
      // Fallback به تم پیش‌فرض در صورت خطا
      _skin = <String, dynamic>{"primary": "#1E3A8A"};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
