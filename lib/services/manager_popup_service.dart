import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// امضای تابع دریافت JSON از سرور (تا سرویس به کلاینت خاصی وابسته نباشد).
typedef ManagerPopupGetJson = Future<Map<String, dynamic>> Function(String path);

class ManagerPopup {
  final String title;
  final String content;
  final String contentFormat; // 'plain' | 'html'
  final String version;

  const ManagerPopup({
    required this.title,
    required this.content,
    required this.contentFormat,
    required this.version,
  });

  bool get isHtml => contentFormat == 'html';
  bool get isEmpty => content.trim().isEmpty;

  factory ManagerPopup.fromJson(Map<String, dynamic> j) => ManagerPopup(
        title: (j['title'] as String?)?.trim().isNotEmpty == true
            ? (j['title'] as String).trim()
            : 'پیام مدیریت',
        content: (j['content'] as String?) ?? '',
        contentFormat: (j['content_format'] as String?) ?? 'plain',
        version: (j['version'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'content': content,
        'content_format': contentFormat,
        'version': version,
      };
}

class ManagerPopupService {
  static const kLastShownDay = 'manager_popup_last_shown_day';
  static const kSeenVersion = 'manager_popup_seen_version';
  static const kCache = 'manager_popup_cache';
  static const kEndpoint = '/api/announcements/manager-popup/';

  final ManagerPopupGetJson getJson;
  ManagerPopupService(this.getJson);

  /// از سرور می‌گیرد؛ در خطای شبکه از آخرین کش استفاده می‌کند.
  Future<ManagerPopup?> fetch() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final data = await getJson(kEndpoint);
      if (data['has_popup'] != true) {
        await prefs.remove(kCache);
        return null;
      }
      final popup = ManagerPopup.fromJson(data);
      await prefs.setString(kCache, jsonEncode(popup.toJson()));
      return popup;
    } catch (_) {
      final raw = prefs.getString(kCache);
      if (raw == null) return null;
      try {
        return ManagerPopup.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }
  }

  /// یک‌بار در روز؛ اگر ادمین متن را عوض کند (version جدید) همان روز یک‌بار دیگر.
  Future<bool> shouldShow(ManagerPopup p) async {
    if (p.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final today = todayKey();
    if (prefs.getString(kLastShownDay) != today) return true;
    return prefs.getString(kSeenVersion) != p.version;
  }

  Future<void> markShown(ManagerPopup p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kLastShownDay, todayKey());
    await prefs.setString(kSeenVersion, p.version);
  }

  /// تاریخ محلی دستگاه (نه UTC) — وگرنه بامداد باگ می‌شود.
  static String todayKey([DateTime? now]) {
    final n = now ?? DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }
}
