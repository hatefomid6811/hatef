import "dart:async";
import "package:cached_network_image/cached_network_image.dart";
import "package:flutter/material.dart";
import "../services/api_client.dart";
import "ticker.dart";

/// هدر ثابت همهٔ صفحه‌ها: منو + لوگو + نام مدرسه + کد مدرسه + نوار تیکر.
///
/// هویت مدرسه از بک‌اند و بر اساس کد مستأجر (X-Tenant-ID / school_code) خوانده
/// می‌شود؛ اگر سرور لوگو یا نامی نداشته باشد، از لوگوی بسته‌بندی‌شدهٔ برنامه
/// استفاده می‌شود تا هیچ‌گاه کادر سیاه/خالی دیده نشود.
///
/// چیدمان (طرح بازطراحی‌شده):
/// - پس‌زمینهٔ گرادیانی از `primary` به `primary` تیره‌تر، با خط جداکنندهٔ پایین.
/// - دکمهٔ منوی همبرگری در سمت چپ، لوگو در کادر سفید سایه‌دار در سمت راست.
/// - نام مدرسه درشت (w800) و وسط‌چین، کد مدرسه داخل «پیل» نیمه‌شفاف.
/// - تیکر تمام‌عرض با لبه‌های محو (fade) تا متن بریده به نظر نرسد.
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

  /// لوگو داخل کادر سفید با گوشهٔ گرد و سایهٔ ملایم.
  Widget _logo() {
    final url = _logoUrl;
    Widget img;
    if (url == null || url.isEmpty) {
      img = Image.asset(_fallbackLogo, height: 34, fit: BoxFit.contain);
    } else {
      img = CachedNetworkImage(
        imageUrl: url,
        height: 34,
        fit: BoxFit.contain,
        placeholder: (_, __) =>
            Image.asset(_fallbackLogo, height: 34, fit: BoxFit.contain),
        errorWidget: (_, __, ___) =>
            Image.asset(_fallbackLogo, height: 34, fit: BoxFit.contain),
      );
    }
    return Container(
      width: 42,
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(child: img),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = _schoolName.isNotEmpty ? _schoolName : widget.title;
    final code = _schoolCode.isNotEmpty ? _schoolCode : (ApiClient.tenantId ?? "");
    final Color deepPrimary = Color.alphaBlend(
      Colors.black.withOpacity(0.18),
      scheme.primary,
    );

    return AppBar(
      toolbarHeight: SchoolHeader.totalHeight,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 8,
      automaticallyImplyLeading: false,
      leadingWidth: 44,
      leading: Builder(
        builder: (BuildContext ctx) {
          // فقط وقتی پوسته منو (drawer) دارد دکمهٔ همبرگری نشان داده می‌شود؛
          // در صفحه‌های مستقل بدون drawer دکمه حذف می‌شود تا خطا ندهد.
          final ScaffoldState? sc = Scaffold.maybeOf(ctx);
          if (sc == null || !sc.hasDrawer) return const SizedBox.shrink();
          return IconButton(
            tooltip: "منوی برنامه",
            icon: const Icon(Icons.menu_rounded, size: 24),
            onPressed: sc.openDrawer,
          );
        },
      ),
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [scheme.primary, deepPrimary],
          ),
          border: Border(
            bottom: BorderSide(
              color: Colors.black.withOpacity(0.10),
              width: 1,
            ),
          ),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ردیف هویت: نام و کد وسط‌چین، لوگو در سمت راست.
          SizedBox(
            height: SchoolHeader.rowHeight,
            child: Row(
              children: [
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
                        style: TextStyle(
                          fontFamily: "Vazirmatn",
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          height: 1.2,
                          color: scheme.onPrimary,
                          shadows: [
                            Shadow(
                              color: Colors.black.withOpacity(0.22),
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (_schoolSubtitle.isNotEmpty)
                        Text(
                          _schoolSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: "Vazirmatn",
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            height: 1.2,
                            color: scheme.onPrimary.withOpacity(0.92),
                          ),
                        )
                      else if (code.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "کد مدرسه: $code",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: "Vazirmatn",
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              height: 1.2,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _logo(),
                if (widget.onSupportTap != null)
                  IconButton(
                    tooltip: "پشتیبانی تلگرام",
                    icon: const Icon(Icons.support_agent, size: 22),
                    onPressed: widget.onSupportTap,
                  )
                else
                  const SizedBox(width: 4),
              ],
            ),
          ),
          // تیکر تمام‌عرض با لبه‌های محو.
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Ticker(
                text: _ticker,
                height: SchoolHeader.tickerHeight,
                fontSize: 14,
                fadeEdges: true,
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
