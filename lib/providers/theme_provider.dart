import 'package:flutter/material.dart';
import '../services/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  Map<String, dynamic> _skin = {};
  bool _isLoading = false;

  Map<String, dynamic> get skin => _skin;
  bool get isLoading => _isLoading;

  Future<void> loadSchoolSkin(String schoolCode) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await ApiClient.instance.get('/api/v1/tenants/schools/$schoolCode/skin/', auth: false);
      if (response != null && response is Map) {
        _skin = Map<String, dynamic>.from(response);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("school_skin", _skin.containsKey("theme") ? _skin["theme"].toString() : _skin.toString());
      }
    } catch (_) {
      // Fallback به تم پیش‌فرض در صورت خطا
      _skin = {"primary": "#1E3A8A"};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
