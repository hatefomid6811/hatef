import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// امضای تابع دریافت JSON از سرور (تا سرویس به کلاینت خاصی وابسته نباشد).
typedef ManagerPopupGetJson = Future<Map<String, dynamic>> Function(
    String path);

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
  static const kLastShownAt = 'manager_popup_last_shown_at';
  static const kCache = 'manager_popup_cache';
  static const kEndpoint = '/api/v1/announcements/manager-popup/';

  final ManagerPopupGetJson getJson;
  final String scope;
  final bool cacheEnabled;
  final DateTime Function() _now;

  ManagerPopupService(
    this.getJson, {
    this.scope = '',
    this.cacheEnabled = true,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  String _key(String name) => scope.isEmpty ? name : '$name:$scope';

  /// از سرور می‌گیرد؛ در خطای شبکه از آخرین کش استفاده می‌کند.
  Future<ManagerPopup?> fetch() async {
    final prefs = cacheEnabled ? await SharedPreferences.getInstance() : null;
    try {
      final data = await getJson(kEndpoint);
      if (data['has_popup'] != true) {
        await prefs?.remove(_key(kCache));
        return null;
      }
      final popup = ManagerPopup.fromJson(data);
      await prefs?.setString(_key(kCache), jsonEncode(popup.toJson()));
      return popup;
    } catch (_) {
      final raw = prefs?.getString(_key(kCache));
      if (raw == null) return null;
      try {
        return ManagerPopup.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    }
  }

  /// A rolling 24-hour window, even if the admin publishes a new version.
  Future<bool> shouldShow(ManagerPopup p) async {
    if (p.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_key(kLastShownAt));
    return last == null ||
        _now().millisecondsSinceEpoch - last >=
            const Duration(hours: 24).inMilliseconds;
  }

  Future<void> markShown() async {
    final shownAt = _now().millisecondsSinceEpoch;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(kLastShownAt), shownAt);
  }
}
