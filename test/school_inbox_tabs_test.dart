import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/modules/messages/school_inbox_tabs.dart';

void main() {
  test('inbox badges sum messages, group classroom kinds and retain unknowns', () {
    final totals = schoolInboxTotals([
      {'kind': 'broadcast', 'unread_count': 5},
      {'kind': 'channel', 'unread_count': '2'},
      {'kind': 'classroom', 'unread_count': 3},
      {'kind': 'custom_group', 'unread_count': '4'},
      {'kind': 'group', 'unread_count': -1},
      {'kind': 'direct', 'unread_count': 1},
      {'kind': 'other', 'unread_count': 6},
    ]);
    expect(totals, {
      SchoolInboxTab.all: 21,
      SchoolInboxTab.announcements: 7,
      SchoolInboxTab.groups: 7,
      SchoolInboxTab.personal: 1,
    });
    expect(schoolUnreadCount({'unread_count': 'invalid'}), 0);
    expect(schoolInboxDigits(103), '۱۰۳');
  });

  test('legacy announcement and group metadata still classify', () {
    expect(
      SchoolInboxTab.category({'title': 'کانال اطلاعیه‌های مدرسه'}),
      SchoolInboxTab.announcements,
    );
    expect(
      SchoolInboxTab.category({'is_group': true}),
      SchoolInboxTab.groups,
    );
  });

  testWidgets('RTL tabs show badges and move the highlight to the tapped tab',
      (tester) async {
    var selected = SchoolInboxTab.all;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => SchoolInboxTabs(
            selected: selected,
            totals: const {
              SchoolInboxTab.all: 140,
              SchoolInboxTab.announcements: 2,
              SchoolInboxTab.personal: 0,
            },
            onSelected: (tab) => setState(() => selected = tab),
          ),
        ),
      ),
    ));
    expect(find.text('۹۹+'), findsOneWidget);
    expect(find.text('۲'), findsOneWidget);
    expect(find.byType(Badge), findsNWidgets(2));
    final labels = ['همه', 'کانال‌ها', 'گروه‌ها', 'خصوصی'];
    final tabs = labels.map((label) => find.text(label)).toList();
    for (final tab in tabs) {
      expect(tab, findsOneWidget);
    }
    for (var i = 1; i < tabs.length; i++) {
      expect(tester.getCenter(tabs[i - 1]).dx,
          greaterThan(tester.getCenter(tabs[i]).dx));
    }
    for (final icon in [
      Icons.forum_outlined,
      Icons.campaign_outlined,
      Icons.groups_outlined,
      Icons.lock_outline,
    ]) {
      expect(find.byIcon(icon), findsOneWidget);
    }
    BoxDecoration decorationFor(SchoolInboxTab tab) => tester
        .widget<AnimatedContainer>(find.byKey(ValueKey(tab)))
        .decoration! as BoxDecoration;

    expect(decorationFor(SchoolInboxTab.all).gradient, isNotNull);
    expect(decorationFor(SchoolInboxTab.announcements).gradient, isNull);
    await tester.tap(tabs[1]);
    await tester.pumpAndSettle();
    expect(selected, SchoolInboxTab.announcements);
    expect(decorationFor(SchoolInboxTab.all).gradient, isNull);
    expect(decorationFor(SchoolInboxTab.announcements).gradient, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
