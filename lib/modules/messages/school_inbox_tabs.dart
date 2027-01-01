import 'package:flutter/material.dart';

enum SchoolInboxTab {
  all('همه', Icons.auto_stories_outlined),
  announcements('اطلاعیه‌ها', Icons.campaign_outlined),
  groups('کلاس‌ها و گروه‌ها', Icons.school_outlined),
  personal('خصوصی', Icons.mail_outline);

  const SchoolInboxTab(this.label, this.icon);

  final String label;
  final IconData icon;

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
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final quiet = dark ? const Color(0xFF253A32) : const Color(0xFFF8EDD6);
    final ink = dark ? const Color(0xFFF8EDD6) : const Color(0xFF24483A);
    const chalkboard = Color(0xFF184536);
    const brass = Color(0xFFBD9353);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            for (final tab in SchoolInboxTab.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: Semantics(
                  selected: tab == selected,
                  button: true,
                  excludeSemantics: true,
                  label: (totals[tab] ?? 0) > 0
                      ? '${tab.label}، ${schoolInboxDigits(totals[tab]!)} پیام خوانده‌نشده'
                      : tab.label,
                  onTap: () => onSelected(tab),
                  child: Material(
                    clipBehavior: Clip.antiAlias,
                    color: tab == selected ? chalkboard : quiet,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        color: tab == selected
                            ? brass
                            : brass.withOpacity(.45),
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(13),
                        bottom: Radius.circular(5),
                      ),
                    ),
                    child: InkWell(
                      onTap: () => onSelected(tab),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    tab.icon,
                                    size: 18,
                                    color: tab == selected
                                        ? const Color(0xFFF1D49C)
                                        : ink,
                                  ),
                                  if ((totals[tab] ?? 0) > 0) ...[
                                    const SizedBox(width: 4),
                                    Badge(
                                      backgroundColor: const Color(0xFFA22E2B),
                                      textColor: Colors.white,
                                      label: Text(
                                        totals[tab]! > 99
                                            ? '۹۹+'
                                            : schoolInboxDigits(totals[tab]!),
                                        textDirection: TextDirection.ltr,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                tab.label,
                                style: TextStyle(
                                  color: tab == selected ? Colors.white : ink,
                                  fontSize: 11,
                                  fontWeight: tab == selected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
