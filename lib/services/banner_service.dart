import "package:flutter/foundation.dart";
import "api_client.dart";

/// Fetches banners from the backend and provides the slider slides and support link.
class BannerService {
  BannerService(this.api);
  final ApiClient api;

  final String telegramUrl = "https://t.me/hatef_support";

  static const fallback = [
    {"title": "پشتیبانی تلگرام هاتف", "image": "https://t.me/i/userpic/320/hatef_support.jpg", "view_count": "1024"},
    {"title": "ثبت‌نام سال تحصیلی جدید", "image": "https://placehold.co/600x200/22335c/ffffff?text=Register", "view_count": "876"},
    {"title": "کلاس‌های آنلاین اسکای‌روم", "image": "https://placehold.co/600x200/0f62fe/ffffff?text=Skyroom", "view_count": "2310"},
  ];

  /// Fetch live banners; falls back to the 3 default slides.
  Future<List<Map<String, String>>> fetchBanners() async {
    try {
      final data = await ApiClient.instance.get("/api/v1/banners/", auth: false);
      if (data is List && data.isNotEmpty) {
        return [
          for (final b in data.take(3))
            {
              "id": (b["id"] ?? "").toString(),
              "title": (b["title"] ?? "").toString(),
              "image": (b["image_url"] ?? b["image"] ?? "").toString(),
              "view_count": (b["view_count"] ?? "0").toString(),
            }
        ];
      }
    } catch (_) {}
    return fallback;
  }

  /// Fetch banners grouped by their named home-screen slots.
  Future<Map<String, dynamic>> groupedBanners() async {
    try {
      final response = await ApiClient.instance.get('/api/v1/banners/grouped/', auth: false);
      if (response is Map<String, dynamic>) {
        return response;
      }
    } catch (e) {
      debugPrint('Failed to load grouped banners: $e');
    }
    return {};
  }

  /// Records a public impression for a banner.
  Future<Map<String, dynamic>?> recordView(String bannerId) async {
    try {
      final data = await ApiClient.instance.post("/api/v1/banners/$bannerId/view/", {}, auth: false);
      return data is Map<String, dynamic> ? data : null;
    } catch (_) {
      return null;
    }
  }
}
