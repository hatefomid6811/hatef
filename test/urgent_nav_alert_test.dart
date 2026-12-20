import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/widgets/app_bottom_nav.dart';
import 'package:hatef_mobile/widgets/hatef_motion.dart';

void main() {
  testWidgets('urgent button still works and the alert stops when read',
      (tester) async {
    int? tapped;
    Widget app(int unread) => MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomNav(
              currentIndex: 0,
              onTap: (index) => tapped = index,
              unreadUrgentCount: unread,
            ),
          ),
        );
    await tester.pumpWidget(app(1));
    final alert = find.byType(UrgentIconFlash);
    expect(alert, findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    BoxDecoration decoration() => tester
        .widget<DecoratedBox>(
            find.descendant(of: alert, matching: find.byType(DecoratedBox)))
        .decoration as BoxDecoration;
    await tester.pump();
    final initial = decoration().color;
    await tester.pump(const Duration(milliseconds: 350));
    expect(decoration().color, isNot(initial));
    await tester.tap(find.bySemanticsLabel(RegExp('خبر فوری')));
    expect(tapped, AppBottomNav.urgentNewsIndex);
    await tester.pumpWidget(app(0));
    expect(alert, findsNothing);
    expect(find.text('1'), findsNothing);
  });
}
