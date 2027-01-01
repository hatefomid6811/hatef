import 'package:flutter/material.dart';

enum SchoolInboxTab {
  all('همه', Icons.auto_stories_outlined),
  announcements('کانال‌ها', Icons.campaign_outlined),
  groups('گروه‌ها', Icons.school_outlined),
  personal('خصوصی', Icons.mail_outline);

  const SchoolInboxTab(this.label, this.icon);

  final String label;
  final IconData icon;

  IconData get tabIcon => switch (this) {
        SchoolInboxTab.all => Icons.forum_outlined,
        SchoolInboxTab.announcements => Icons.campaign_outlined,
        SchoolInboxTab.groups => Icons.groups_outlined,
        SchoolInboxTab.personal => Icons.lock_outline,
      };

  static SchoolInboxTab category(Map<dynamic, dynamic> thread) {
    for (final key in ['kind', 'thread_type', 'type']) {
      final value = thread[key];
      if (value is! String) continue;
      switch (value.trim().toLowerCase()) {
        case 'channel':
        case 'broadcast':
          return announcements;
        case 'classroom':
        case 'group':
        case 'custom_group':
          return groups;
        case 'direct':
        case 'private':
        case 'dm':
          return personal;
      }
    }
    if (thread['is_channel'] == true) return announcements;
    if (thread['is_group'] == true) return groups;
    if (thread['is_private'] == true || thread['is_direct'] == true) {
      return personal;
    }
    final title = thread['title'] ?? thread['subject'];
    if (title is String &&
        title.trim().replaceAll('\u200c', ' ') == 'کانال اطلاعیه های مدرسه') {
      return announcements;
    }
    return all;
  }
}

int schoolUnreadCount(Map<dynamic, dynamic> thread) {
  final raw = thread['unread_count'];
  final count = raw is int ? raw : int.tryParse('$raw') ?? 0;
  return count > 0 ? count : 0;
}

String schoolInboxDigits(Object value) => value.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
    );

Map<SchoolInboxTab, int> schoolInboxTotals(
  Iterable<Map<dynamic, dynamic>> threads,
) {
  final totals = {for (final tab in SchoolInboxTab.values) tab: 0};
  for (final thread in threads) {
    final count = schoolUnreadCount(thread);
    final category = SchoolInboxTab.category(thread);
    totals[SchoolInboxTab.all] = totals[SchoolInboxTab.all]! + count;
    if (category != SchoolInboxTab.all) {
      totals[category] = totals[category]! + count;
    }
  }
  return totals;
}

class SchoolInboxTabs extends StatelessWidget {
  const SchoolInboxTabs({
    super.key,
    required this.selected,
    required this.totals,
    required this.onSelected,
  });

  final SchoolInboxTab selected;
  final Map<SchoolInboxTab, int> totals;
  final ValueChanged<SchoolInboxTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final minWidth = 32.0 + 256.0 * (textScale < 1 ? 1.0 : textScale);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: constraints.maxWidth < minWidth
                  ? minWidth
                  : constraints.maxWidth,
              child: CustomPaint(
                painter: _InboxTabRailPainter(dark: dark),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    children: [
                      for (final tab in SchoolInboxTab.values) ...[
                        if (tab != SchoolInboxTab.all)
                          SizedBox(
                            width: 1,
                            height: 30,
                            child: ColoredBox(
                              color: dark
                                  ? const Color(0xFF58515F)
                                  : const Color(0xFFD4C9C6),
                            ),
                          ),
                        Expanded(child: _buildTab(context, tab, dark: dark)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(
    BuildContext context,
    SchoolInboxTab tab, {
    required bool dark,
  }) {
    final active = tab == selected;
    final unread = totals[tab] ?? 0;
    final ink = active
        ? const Color(0xFF582BAE)
        : (dark ? const Color(0xFFF1EAE5) : const Color(0xFF373139));
    const corners = BorderRadius.all(Radius.circular(20));
    final icon = Icon(tab.tabIcon, size: 24, color: ink);
    return Semantics(
      selected: active,
      button: true,
      excludeSemantics: true,
      label: unread > 0
          ? '${tab.label}، ${schoolInboxDigits(unread)} پیام خوانده‌نشده'
          : tab.label,
      onTap: () => onSelected(tab),
      child: AnimatedContainer(
        key: ValueKey(tab),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          borderRadius: corners,
          gradient: active
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomRight,
                  colors: [Colors.white, Color(0xFFE8DFFF)],
                )
              : null,
          border: Border.all(
            color: active ? const Color(0xFFF8F3FF) : Colors.transparent,
          ),
          boxShadow: active
              ? const [
                  BoxShadow(
                    color: Color(0x335B38A7),
                    offset: Offset(0, 3),
                    blurRadius: 7,
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: corners,
            onTap: () => onSelected(tab),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (unread > 0)
                      Badge(
                        backgroundColor: const Color(0xFFA22E2B),
                        textColor: Colors.white,
                        label: Text(
                          unread > 99 ? '۹۹+' : schoolInboxDigits(unread),
                          textDirection: TextDirection.ltr,
                        ),
                        child: icon,
                      )
                    else
                      icon,
                    const SizedBox(height: 3),
                    Text(
                      tab.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ink,
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InboxTabRailPainter extends CustomPainter {
  const _InboxTabRailPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bounds = Offset.zero & size;
    final back = Path()
      ..moveTo(w * .03, h * .40)
      ..cubicTo(w * .10, -h * .08, w * .23, h * .19, w * .45, h * .22)
      ..cubicTo(w * .72, h * .26, w * .86, -h * .12, w * .96, h * .14)
      ..cubicTo(w, h * .32, w, h * .77, w * .94, h * .87)
      ..cubicTo(w * .88, h * 1.04, w * .74, h * .77, w * .54, h * .84)
      ..cubicTo(w * .29, h * .87, w * .12, h * 1.01, w * .05, h * .86)
      ..cubicTo(0, h * .78, 0, h * .56, w * .03, h * .40)
      ..close();
    final face = Path()
      ..moveTo(w * .025, h * .48)
      ..cubicTo(w * .06, h * .01, w * .19, h * .10, w * .34, h * .14)
      ..cubicTo(w * .46, h * .21, w * .56, h * .05, w * .69, h * .12)
      ..cubicTo(w * .81, h * .20, w * .91, -h * .02, w * .96, h * .18)
      ..cubicTo(w * .99, h * .31, w * .99, h * .70, w * .955, h * .81)
      ..cubicTo(w * .90, h * .99, w * .79, h * .80, w * .67, h * .84)
      ..cubicTo(w * .53, h * .94, w * .39, h * .81, w * .27, h * .86)
      ..cubicTo(w * .15, h * .93, w * .01, h * .91, w * .025, h * .48)
      ..close();
    canvas.drawShadow(back, const Color(0xFF685189), 3, false);
    canvas.drawPath(
      back,
      Paint()
        ..shader = LinearGradient(
          colors: dark
              ? const [Color(0xFF7950AB), Color(0xFF368E85)]
              : const [Color(0xFFBE93F4), Color(0xFFA2E6D8)],
        ).createShader(bounds),
    );
    canvas.drawShadow(face, const Color(0xFF655566), 2, false);
    canvas.drawPath(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF423B49), Color(0xFF302B37)]
              : const [Color(0xFFFFFAF5), Color(0xFFF1E9E5)],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_InboxTabRailPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
