import "dart:async";
import "package:cached_network_image/cached_network_image.dart";
import "package:flutter/material.dart";
import "../services/api_client.dart";
import "ticker.dart";

/// هدر ثابت همهٔ صفحه‌ها: لوگو + نام مدرسه + شعار + کد مدرسه + نوار تیکر.
///
/// هویت مدرسه از بک‌اند و بر اساس کد مستأجر (X-Tenant-ID / school_code) خوانده
/// می‌شود؛ اگر سرور لوگو یا نامی نداشته باشد، از لوگوی بسته‌بندی‌شدهٔ برنامه
/// استفاده می‌شود تا هیچ‌گاه کادر سیاه/خالی دیده نشود.
///
/// چیدمان (مطابق طرح تأییدشدهٔ کاربر):
/// - کادر رنگی بالا: لوگو در سمت راست، نام مدرسه درشت و وسط‌چین، شعار زیر آن.
/// - تیکر: بلافاصله زیر کادر رنگی، تمام‌عرض با حاشیهٔ کم، ارتفاع ۵۰.
/// - هیچ دکمهٔ بازگشتی در هدر نیست (بازگشت با دکمهٔ سیستم/سوایپ انجام می‌شود).
class SchoolHeader extends StatefulWidget implements PreferredSizeWidget {
  const SchoolHeader({super.key, this.title = "هاتف", this.onSupportTap});

  final String title;
  final VoidCallback? onSupportTap;

  static const double rowHeight = 52;
  static const double tickerHeight = 50;
  static const double tickerBottomGap = 4;
  static const double totalHeight = rowHeight + tickerHeight + tickerBottomGap;

  @override
  Size get preferredSize => const Size.fromHeight(totalHeight);

  @override
  State<SchoolHeader> createState() => _SchoolHeaderState();
}

class _SchoolHeaderState extends State<SchoolHeader> {
  String _schoolName = "";
  String _schoolSubtitle = "";
  String _schoolCode = "";
  String? _logoUrl;
  String _ticker = "";

  static const String _fallbackLogo = "assets/images/logo_transparent.png";

  static const List<String> defaultTicker = [
    "به سامانه هاتف خوش آمدید",
    "اعلانات مهم مدرسه را هر روز دنبال کنید",
    "پشتیبانی تلگرام هاتف در دسترس شماست",
    "کلاس‌های آنلاین اسکای‌روم فعال است",
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _loadSkin();
    await _loadTicker();
  }

  /// نام/شعار/لوگو/کد مدرسه از پوستهٔ همان مستأجر.
  Future<void> _loadSkin() async {
    final code = (ApiClient.tenantId ?? "").trim();
    if (code.isEmpty) return;
    try {
      final dynamic data = await ApiClient.instance.schoolSkin(code);
      if (!mounted || data is! Map) return;
      final theme = data["theme"];
      final themeMap = theme is Map ? theme : const {};
      final String name =
          (data["name"] ?? themeMap["title"] ?? "").toString().trim();
      final String subtitle = (data["slogan"] ??
              data["subtitle"] ??
              data["motto"] ??
              themeMap["subtitle"] ??
              themeMap["slogan"] ??
              "")
          .toString()
          .trim();
      String logo =
          (data["logo_url"] ?? themeMap["logo"] ?? "").toString().trim();
      // مسیرهای نسبی رسانهٔ بک‌اند به URL کامل تبدیل می‌شوند.
      if (logo.isNotEmpty && !logo.startsWith("http")) {
        final base = ApiClient.baseUrl.replaceAll(RegExp(r"/+$"), "");
        logo = logo.startsWith("/") ? "$base$logo" : "$base/$logo";
      }
      setState(() {
        _schoolCode = (data["code"] ?? code).toString().trim();
        if (name.isNotEmpty) _schoolName = name;
        if (subtitle.isNotEmpty) _schoolSubtitle = subtitle;
        if (logo.isNotEmpty) _logoUrl = logo;
      });
    } catch (_) {
      // بی‌صدا: هویت پیش‌فرض بسته‌بندی‌شده نمایش داده می‌شود.
    }
  }

  /// متن تیکر (تا ۴ پیام، جداشده با ||).
  Future<void> _loadTicker() async {
    try {
      final dynamic data =
          await ApiClient.instance.get("/api/v1/tenant/ticker/", auth: false);
      if (!mounted) return;
      final String t = data is Map ? (data["ticker_text"]?.toString() ?? "") : "";
      final String name =
          data is Map ? (data["name"]?.toString() ?? "").trim() : "";
      setState(() {
        if (name.isNotEmpty && _schoolName.isEmpty) _schoolName = name;
        _ticker = t.trim().isNotEmpty
            ? t
                .split("||")
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .take(4)
                .join("   •   ")
            : defaultTicker.join("   •   ");
      });
    } catch (_) {
      if (mounted) setState(() => _ticker = defaultTicker.join("   •   "));
    }
  }

  Widget _logo() {
    final url = _logoUrl;
    if (url == null || url.isEmpty) {
      return Image.asset(_fallbackLogo, height: 42, fit: BoxFit.contain);
    }
    return CachedNetworkImage(
      imageUrl: url,
      height: 42,
      fit: BoxFit.contain,
      placeholder: (_, __) =>
          Image.asset(_fallbackLogo, height: 42, fit: BoxFit.contain),
      errorWidget: (_, __, ___) =>
          Image.asset(_fallbackLogo, height: 42, fit: BoxFit.contain),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = _schoolName.isNotEmpty ? _schoolName : widget.title;
    final code = _schoolCode.isNotEmpty ? _schoolCode : (ApiClient.tenantId ?? "");

    return AppBar(
      toolbarHeight: SchoolHeader.totalHeight,
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      titleSpacing: 10,
      automaticallyImplyLeading: false,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // کادر رنگی هویت: لوگو راست، نام و شعار وسط‌چین.
          SizedBox(
            height: SchoolHeader.rowHeight,
            child: Row(
              children: [
                _logo(),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: "Vazirmatn",
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      if (_schoolSubtitle.isNotEmpty)
                        Text(
                          _schoolSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: "Vazirmatn",
                            fontSize: 11,
                            height: 1.3,
                            color: scheme.onPrimary.withOpacity(0.9),
                          ),
                        )
                      else if (code.isNotEmpty)
                        Text(
                          "کد مدرسه: $code",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: "Vazirmatn",
                            fontSize: 11,
                            height: 1.3,
                            color: scheme.onPrimary.withOpacity(0.85),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.onSupportTap != null)
                  IconButton(
                    tooltip: "پشتیبانی تلگرام",
                    icon: const Icon(Icons.support_agent, size: 22),
                    onPressed: widget.onSupportTap,
                  )
                else
                  const SizedBox(width: 42),
              ],
            ),
          ),
          // تیکر تمام‌عرض، چسبیده به کادر بالا، با حاشیهٔ کم.
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Ticker(
                text: _ticker,
                height: SchoolHeader.tickerHeight,
                fontSize: 14,
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// نام قدیمی برای سازگاری با فراخوانی‌های موجود.
typedef AppHeader = SchoolHeader;
