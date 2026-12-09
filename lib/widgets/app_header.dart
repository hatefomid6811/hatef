import "dart:async";
import "package:cached_network_image/cached_network_image.dart";
import "package:flutter/material.dart";
import "../services/api_client.dart";
import "ticker.dart";

/// هدر ثابت همهٔ صفحه‌ها: نام مدرسه + لوگو + کد مدرسه + نوار تیکر.
///
/// هویت مدرسه از بک‌اند و بر اساس کد مستأجر (X-Tenant-ID / school_code) خوانده
/// می‌شود؛ اگر سرور لوگو یا نامی نداشته باشد، از لوگوی بسته‌بندی‌شدهٔ برنامه
/// استفاده می‌شود تا هیچ‌گاه کادر سیاه/خالی دیده نشود.
///
/// چیدمان (مطابق اسپک تأییدشده):
/// - ارتفاع کل ۹۶ (ردیف هویت ۴۴ + فاصلهٔ ۲ + تیکر ۵۰).
/// - لوگو ۳۶، نام مدرسه ۱۶/بولد، کد مدرسه ۱۱ با شفافیت ۰٫۸۵.
/// - تیکر: ارتفاع ۵۰، فونت Vazirmatn ۱۴، پس‌زمینهٔ primaryContainer.
class SchoolHeader extends StatefulWidget implements PreferredSizeWidget {
  const SchoolHeader({
    super.key,
    this.title = "هاتف",
    this.onSupportTap,
    this.onBack,
  });

  final String title;
  final VoidCallback? onSupportTap;

  /// اگر مقدار داشته باشد، دکمهٔ بازگشت در ابتدای هدر نمایش داده می‌شود
  /// (زمانی که یک صفحهٔ فرعی داخل پوسته باز است).
  final VoidCallback? onBack;

  static const double rowHeight = 44;
  static const double tickerHeight = 50;
  static const double totalHeight = rowHeight + 2 + tickerHeight;

  @override
  Size get preferredSize => const Size.fromHeight(totalHeight);

  @override
  State<SchoolHeader> createState() => _SchoolHeaderState();
}

class _SchoolHeaderState extends State<SchoolHeader> {
  String _schoolName = "";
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

  /// نام/لوگو/کد مدرسه از پوستهٔ همان مستأجر.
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
      return Image.asset(_fallbackLogo, height: 36, fit: BoxFit.contain);
    }
    return CachedNetworkImage(
      imageUrl: url,
      height: 36,
      fit: BoxFit.contain,
      placeholder: (_, __) =>
          Image.asset(_fallbackLogo, height: 36, fit: BoxFit.contain),
      errorWidget: (_, __, ___) =>
          Image.asset(_fallbackLogo, height: 36, fit: BoxFit.contain),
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
      titleSpacing: 8,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: SchoolHeader.rowHeight,
            child: Row(
              children: [
                _logo(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: "Vazirmatn",
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      if (code.isNotEmpty)
                        Text(
                          "کد مدرسه: $code",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
              ],
            ),
          ),
          const SizedBox(height: 2),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Ticker(
              text: _ticker,
              height: SchoolHeader.tickerHeight,
              fontSize: 14,
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
      actions: [
        if (widget.onBack != null)
          IconButton(
            tooltip: "بازگشت",
            icon: const Icon(Icons.arrow_forward),
            onPressed: widget.onBack,
          ),
        if (widget.onSupportTap != null)
          IconButton(
            tooltip: "پشتیبانی تلگرام",
            icon: const Icon(Icons.support_agent),
            onPressed: widget.onSupportTap,
          ),
      ],
    );
  }
}

/// نام قدیمی برای سازگاری با فراخوانی‌های موجود.
typedef AppHeader = SchoolHeader;
