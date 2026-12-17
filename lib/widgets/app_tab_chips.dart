import 'package:flutter/material.dart';

/// یک آیتم تب: متن + آیکون
class AppTabItem {
  final String label;
  final IconData icon;
  const AppTabItem(this.label, this.icon);
}

/// پالت رنگی یک تب (رنگ اختصاصی و غیرتکراری در کل اپ)
class AppTabPalette {
  final Color accent;
  final Color gradStart;
  final Color gradEnd;
  final Color softStart;
  final Color softEnd;
  final Color border;
  final Color textStrong;
  final Color textSoft;
  const AppTabPalette({
    required this.accent,
    required this.gradStart,
    required this.gradEnd,
    required this.softStart,
    required this.softEnd,
    required this.border,
    this.textStrong = const Color(0xFF1F2A44),
    this.textSoft = const Color(0xFF6B7A90),
  });
}

/// ۱۷ پالت متمایز؛ هر تب در کل اپ یکی از این‌ها را می‌گیرد و تکراری نمی‌شود
class AppTabPalettes {
  static const List<AppTabPalette> all = [
    // 0 بنفش
    AppTabPalette(accent: Color(0xFF6C5CE7), gradStart: Color(0xFF7B6CF6), gradEnd: Color(0xFF5B4BE0), softStart: Color(0xFFEFEDFF), softEnd: Color(0xFFF8F7FF), border: Color(0xFFD9D3FF)),
    // 1 سبز فیروزه‌ای
    AppTabPalette(accent: Color(0xFF12B886), gradStart: Color(0xFF19C79A), gradEnd: Color(0xFF0FA37C), softStart: Color(0xFFE6FAF4), softEnd: Color(0xFFF4FDFA), border: Color(0xFFBFEFE1)),
    // 2 آبی
    AppTabPalette(accent: Color(0xFF2F80ED), gradStart: Color(0xFF4A9BFF), gradEnd: Color(0xFF2472E0), softStart: Color(0xFFE8F2FF), softEnd: Color(0xFFF5FAFF), border: Color(0xFFC7DEFF)),
    // 3 کهربایی
    AppTabPalette(accent: Color(0xFFEE8A2E), gradStart: Color(0xFFFFB65C), gradEnd: Color(0xFFEE8A2E), softStart: Color(0xFFFFF3E4), softEnd: Color(0xFFFFFAF3), border: Color(0xFFFFDCB5)),
    // 4 صورتی
    AppTabPalette(accent: Color(0xFFE0437A), gradStart: Color(0xFFF76D9B), gradEnd: Color(0xFFE0437A), softStart: Color(0xFFFFEAF1), softEnd: Color(0xFFFFF6F9), border: Color(0xFFFFC9DC)),
    // 5 نیلی
    AppTabPalette(accent: Color(0xFF3F51B5), gradStart: Color(0xFF5C6BC0), gradEnd: Color(0xFF3949AB), softStart: Color(0xFFEAECFB), softEnd: Color(0xFFF6F7FE), border: Color(0xFFC9CEF5)),
    // 6 فیروزه‌ای روشن
    AppTabPalette(accent: Color(0xFF00ACC1), gradStart: Color(0xFF26C6DA), gradEnd: Color(0xFF0097A7), softStart: Color(0xFFE4F8FB), softEnd: Color(0xFFF4FDFE), border: Color(0xFFB6EAF2)),
    // 7 ارغوانی
    AppTabPalette(accent: Color(0xFF9C27B0), gradStart: Color(0xFFB44BD6), gradEnd: Color(0xFF8E1FA3), softStart: Color(0xFFF6E9FB), softEnd: Color(0xFFFCF5FE), border: Color(0xFFE3C2F0)),
    // 8 زیتونی
    AppTabPalette(accent: Color(0xFF689F38), gradStart: Color(0xFF95C95A), gradEnd: Color(0xFF689F38), softStart: Color(0xFFF0F8E6), softEnd: Color(0xFFF9FDF4), border: Color(0xFFD3E8BC)),
    // 9 قهوه‌ای
    AppTabPalette(accent: Color(0xFF8D6E63), gradStart: Color(0xFFB99C90), gradEnd: Color(0xFF8D6E63), softStart: Color(0xFFF5EFEC), softEnd: Color(0xFFFBF8F6), border: Color(0xFFE0D2CB)),
    // 10 نارنجی تند
    AppTabPalette(accent: Color(0xFFD84315), gradStart: Color(0xFFFF7043), gradEnd: Color(0xFFD84315), softStart: Color(0xFFFFEDE6), softEnd: Color(0xFFFFF7F3), border: Color(0xFFFFC9B5)),
    // 11 خاکستری آبی
    AppTabPalette(accent: Color(0xFF546E7A), gradStart: Color(0xFF78909C), gradEnd: Color(0xFF455A64), softStart: Color(0xFFEDF2F4), softEnd: Color(0xFFF7FAFB), border: Color(0xFFCBD8DD)),
    // 12 خردلی
    AppTabPalette(accent: Color(0xFFC9A227), gradStart: Color(0xFFE6C158), gradEnd: Color(0xFFC9A227), softStart: Color(0xFFFBF5E2), softEnd: Color(0xFFFEFAEF), border: Color(0xFFEEDFB4)),
    // 13 سبز جنگلی
    AppTabPalette(accent: Color(0xFF2E7D32), gradStart: Color(0xFF4CAF50), gradEnd: Color(0xFF2E7D32), softStart: Color(0xFFE9F6EA), softEnd: Color(0xFFF5FBF5), border: Color(0xFFC3E2C5)),
    // 14 سرمه‌ای
    AppTabPalette(accent: Color(0xFF283593), gradStart: Color(0xFF3F51B5), gradEnd: Color(0xFF1A237E), softStart: Color(0xFFE8EAF6), softEnd: Color(0xFFF5F6FC), border: Color(0xFFC5CAE9)),
    // 15 زرشکی
    AppTabPalette(accent: Color(0xFFAD1457), gradStart: Color(0xFFD81B60), gradEnd: Color(0xFF880E4F), softStart: Color(0xFFFCE8F0), softEnd: Color(0xFFFEF5F9), border: Color(0xFFF3C3D6)),
    // 16 سبز نعنایی
    AppTabPalette(accent: Color(0xFF26A69A), gradStart: Color(0xFF4DB6AC), gradEnd: Color(0xFF00897B), softStart: Color(0xFFE6F5F3), softEnd: Color(0xFFF4FBFA), border: Color(0xFFBDE4E0)),
  ];
  static AppTabPalette of(int index) => all[index % all.length];
}

/// نوار چیپ‌های تب — جایگزین مستقیم TabBar
/// [paletteOffset] شماره رنگ شروع برای این صفحه (تا رنگ تب‌ها در کل اپ تکراری نشود)
class AppTabChips extends StatelessWidget {
  final TabController controller;
  final List<AppTabItem> items;
  final int paletteOffset;
  final ValueChanged<int>? onChanged;
  const AppTabChips({super.key, required this.controller, required this.items, this.paletteOffset = 0, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final sel = controller.index;
        return SizedBox(
          height: 58,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final p = AppTabPalettes.of(paletteOffset + i);
              final active = i == sel;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  controller.animateTo(i);
                  onChanged?.call(i);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: active
                        ? LinearGradient(colors: [p.gradStart, p.gradEnd], begin: Alignment.topRight, end: Alignment.bottomLeft)
                        : null,
                    color: active ? null : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: active ? Colors.transparent : p.border, width: 1.2),
                    boxShadow: active
                        ? [BoxShadow(color: p.accent.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 5))]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(items[i].icon, size: 18, color: active ? Colors.white : p.accent),
                      const SizedBox(width: 6),
                      Text(
                        items[i].label,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                          color: active ? Colors.white : p.textStrong,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// کارت آیتم لیست: لوگو/عکس سمت راست، متن‌ها سمت چپ، نوار رنگی و گرادیان هم‌رنگ تب
class AppTabCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? date;
  final String? badge;
  final String? imageUrl;
  final String? imageAsset;
  final IconData icon;
  final AppTabPalette palette;
  final VoidCallback? onTap;
  const AppTabCard({
    super.key,
    required this.title,
    this.subtitle,
    this.date,
    this.badge,
    this.imageUrl,
    this.imageAsset,
    this.icon = Icons.image_outlined,
    required this.palette,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [palette.softStart, palette.softEnd], begin: Alignment.topRight, end: Alignment.bottomLeft),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.border, width: 1.2),
          boxShadow: [BoxShadow(color: palette.accent.withOpacity(0.10), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: palette.border, width: 1.2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: (imageUrl != null && imageUrl!.isNotEmpty)
                          ? Image.network(imageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(icon, color: palette.accent, size: 34))
                          : (imageAsset != null && imageAsset!.isNotEmpty)
                              ? Image.asset(
                                  imageAsset!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      Icon(icon, color: palette.accent, size: 34),
                                )
                              : Icon(icon, color: palette.accent, size: 34),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (badge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: [palette.gradStart, palette.gradEnd]),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(icon, size: 13, color: Colors.white),
                                  const SizedBox(width: 4),
                                  Text(badge!, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
                                ],
                              ),
                            ),
                          if (badge != null) const SizedBox(height: 8),
                          Text(title, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: palette.textStrong, height: 1.5)),
                          if (subtitle != null) ...[
                            const SizedBox(height: 6),
                            Text(subtitle!, style: TextStyle(fontSize: 12.5, color: palette.textSoft, height: 1.75)),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (date != null) ...[
                                Icon(Icons.calendar_today_rounded, size: 13, color: palette.textSoft),
                                const SizedBox(width: 4),
                                Text(date!, style: TextStyle(fontSize: 11.5, color: palette.textSoft)),
                              ],
                              const Spacer(),
                              Text('مشاهده', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.accent)),
                              Icon(Icons.chevron_left_rounded, size: 18, color: palette.accent),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(top: 0, bottom: 0, right: 0, child: Container(width: 5, color: palette.accent)),
            ],
          ),
        ),
      ),
    );
  }
}
