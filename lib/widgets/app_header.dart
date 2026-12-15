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
/// - پس‌زمینهٔ خاکستری استاندارد (گرادیان ملایم خاکستری) با خط جداکنندهٔ پایین.
/// - دکمهٔ منوی همبرگری در سمت چپ، لوگو در کادر سفید سایه‌دار در سمت راست.
/// - نام مدرسه درشت (w800) و وسط‌چین، کد مدرسه داخل «پیل» نیمه‌شفاف.
/// - تیکر از هدر خارج شده و در [HeaderTickerBar] **زیر** هدر نمایش داده می‌شود.
/// - هیچ دکمهٔ بازگشتی در هدر نیست (بازگشت با دکمهٔ سیستم/سوایپ انجام می‌شود).
class SchoolHeader extends StatefulWidget implements PreferredSizeWidget {
  const SchoolHeader({super.key, this.title = "هاتف", this.onSupportTap});

  final String title;
  final VoidCallback? onSupportTap;

  static const double rowHeight = 68;
  static const double tickerHeight = 50;
  static const double tickerBottomGap = 4;
  static const double totalHeight = rowHeight;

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

  static const String _fallbackLogo = "assets/images/school_logo.png";

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _loadSkin();
  }

  /// نام/شعار/لوگو/کد مدرسه از پوستهٔ همان مستأجر.
  Future<void> _loadSkin() async {
    final code = ApiClient.tenantId.trim();
    if (code.isEmpty) return;
    try {
      final dynamic data = await ApiClient.schoolSkin(code);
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

  /// لوگو داخل کادر سفید با گوشهٔ گرد و سایهٔ ملایم.
  Widget _logo() {
    final url = _logoUrl;
    Widget img;
    if (url == null || url.isEmpty) {
      img = Image.asset(_fallbackLogo, height: 46, fit: BoxFit.contain);
    } else {
      img = CachedNetworkImage(
        imageUrl: url,
        height: 46,
        fit: BoxFit.contain,
        placeholder: (_, __) =>
            Image.asset(_fallbackLogo, height: 46, fit: BoxFit.contain),
        errorWidget: (_, __, ___) =>
            Image.asset(_fallbackLogo, height: 46, fit: BoxFit.contain),
      );
    }
    return Container(
      width: 58,
      height: 58,
      padding: const EdgeInsets.all(6),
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

  /// دکمهٔ منوی همبرگری در انتهای هدر (جای قبلی لوگو).
  Widget _menuButton(Color fg) {
    return Builder(
      builder: (BuildContext ctx) {
        final ScaffoldState? sc = Scaffold.maybeOf(ctx);
        if (sc == null || !sc.hasDrawer) return const SizedBox(width: 44);
        return IconButton(
          tooltip: "منوی برنامه",
          icon: Icon(Icons.menu_rounded, size: 24, color: fg),
          onPressed: sc.openDrawer,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = _schoolName.isNotEmpty ? _schoolName : widget.title;
    final code = _schoolCode.isNotEmpty ? _schoolCode : ApiClient.tenantId;

    // پس‌زمینهٔ خاکستری استاندارد و یکنواخت (بدون گرادیان تند) + خط تأکید رنگی.
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    // نیمه‌شفاف تا پس‌زمینهٔ ثابت برنامه از پشت هدر هم دیده شود.
    final Color grayBg = isDark
        ? const Color(0xFF1E2733).withOpacity(0.70)
        : const Color(0xFFF5F6F8).withOpacity(0.55);
    final Color fg = isDark ? const Color(0xFFE8EDF3) : const Color(0xFF1F2937);
    final Color fgSoft = isDark ? const Color(0xFFB9C4D2) : const Color(0xFF4B5563);

    return AppBar(
      toolbarHeight: SchoolHeader.totalHeight,
      backgroundColor: Colors.transparent,
      foregroundColor: fg,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 8,
      automaticallyImplyLeading: false,
      leadingWidth: 66,
      // لوگو در جای منو (ابتدای هدر) و منو در جای لوگو (انتهای هدر).
      leading: _menuButton(fg),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 6),
          child: _logo(),
        ),
      ],
      flexibleSpace: Container(
        decoration: BoxDecoration(
          color: grayBg,
          border: Border(
            bottom: BorderSide(color: scheme.primary, width: 2),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
      title: SizedBox(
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
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.1,
                      height: 1.25,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (_schoolSubtitle.isNotEmpty)
                    Text(
                      _schoolSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: "Vazirmatn",
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                        color: fgSoft,
                      ),
                    )
                  else if (code.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.12)
                            : Colors.black.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withOpacity(0.10)
                              : Colors.black.withOpacity(0.06),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        "کد مدرسه: $code",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: "Vazirmatn",
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          height: 1.2,
                          color: fgSoft,
                        ),
                      ),
                    ),
                ],
            ),
            const SizedBox(width: 8),
            _menuButton(fg),
            if (widget.onSupportTap != null)
              IconButton(
                tooltip: "پشتیبانی تلگرام",
                icon: Icon(Icons.support_agent, size: 22, color: fg),
                onPressed: widget.onSupportTap,
              )
            else
              const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// نوار تیکر مستقل که **زیر** هدر ثابت قرار می‌گیرد.
///
/// متن تیکر از همان API پوستهٔ مستأجر خوانده می‌شود (تا ۴ پیام جداشده با `||`).
/// این ویجت از هدر جدا شده تا هدر فقط «نوار هویت» باشد و تیکر تمام‌عرض زیر آن
/// بنشیند (خواستهٔ کارفرما).
class HeaderTickerBar extends StatefulWidget {
  const HeaderTickerBar({super.key});

  static const double height = 50;
  static const double bottomGap = 4;
  static const double totalHeight = height + bottomGap;

  static const List<String> defaultTicker = [
    "به سامانه هاتف خوش آمدید",
    "اعلانات مهم مدرسه را هر روز دنبال کنید",
    "پشتیبانی تلگرام هاتف در دسترس شماست",
    "کلاس‌های آنلاین اسکای‌روم فعال است",
  ];

  @override
  State<HeaderTickerBar> createState() => _HeaderTickerBarState();
}

class _HeaderTickerBarState extends State<HeaderTickerBar> {
  String _ticker = "";

  @override
  void initState() {
    super.initState();
    _loadTicker();
  }

  /// متن تیکر (تا ۴ پیام، جداشده با ||).
  Future<void> _loadTicker() async {
    try {
      final dynamic data =
          await ApiClient.get("/api/v1/tenant/ticker/", auth: false);
      if (!mounted) return;
      final String t = data is Map ? (data["ticker_text"]?.toString() ?? "") : "";
      setState(() {
        _ticker = t.trim().isNotEmpty
            ? t
                .split("||")
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .take(4)
                .join("   •   ")
            : HeaderTickerBar.defaultTicker.join("   •   ");
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _ticker = HeaderTickerBar.defaultTicker.join("   •   ");
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        6,
        0,
        6,
        HeaderTickerBar.bottomGap,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Ticker(
          text: _ticker,
          height: HeaderTickerBar.height,
          fontSize: 14,
          fadeEdges: true,
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}

/// نام قدیمی برای سازگاری با فراخوانی‌های موجود.
typedef AppHeader = SchoolHeader;
