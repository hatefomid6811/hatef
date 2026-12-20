import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hatef_mobile/services/manager_popup_service.dart';
import 'package:hatef_mobile/widgets/manager_popup_dialog.dart';
import 'package:hatef_mobile/widgets/rich_message_text.dart';

Map<String, dynamic> _payload(String content, String version,
        {String format = 'plain'}) =>
    {
      'has_popup': true,
      'title': 'پیام مدیریت',
      'content': content,
      'content_format': format,
      'version': version,
    };

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('دورهٔ ۲۴ ساعته از نیمه‌شب عبور می‌کند و نسخهٔ جدید آن را دور نمی‌زند',
      () async {
    var now = DateTime.utc(2026, 12, 20, 23, 59);
    final service = ManagerPopupService(
      (path) async {
        expect(path, '/api/v1/announcements/manager-popup/');
        return _payload('نسخهٔ جدید', 'v2');
      },
      now: () => now,
      scope: 'school-a',
    );
    final popup = (await service.fetch())!;
    expect(await service.shouldShow(popup), isTrue);
    await service.markShown();
    now = now.add(const Duration(minutes: 2));
    expect(await service.shouldShow(popup), isFalse);
    now = now.add(const Duration(hours: 23, minutes: 57));
    expect(await service.shouldShow(popup), isFalse);
    now = now.add(const Duration(minutes: 1));
    expect(await service.shouldShow(popup), isTrue);
  });

  test('سابقهٔ نمایش برای هر مدرسه جداست', () async {
    final a =
        ManagerPopupService((_) async => _payload('الف', '1'), scope: 'a');
    final b = ManagerPopupService((_) async => _payload('ب', '1'), scope: 'b');
    await a.markShown();
    expect(await a.shouldShow((await a.fetch())!), isFalse);
    expect(await b.shouldShow((await b.fetch())!), isTrue);
  });

  test('متن خالی نمایش داده نمی‌شود', () async {
    final svc = ManagerPopupService((_) async => _payload('   ', 'v1'));
    expect(await svc.shouldShow((await svc.fetch())!), isFalse);
  });

  test('آفلاین از کش', () async {
    final ok = ManagerPopupService((_) async => _payload('کش‌شده', 'v1'));
    await ok.fetch();
    final off = ManagerPopupService((_) async => throw Exception('offline'));
    expect((await off.fetch())?.content, 'کش‌شده');
  });

  test('HTML: برچسب‌ها حذف و متن خوانا می‌شود', () {
    final spans =
        parseRichSpans('<b>سلام</b> <i>دنیا</i><br>خط۲', const TextStyle());
    final txt = spans.map((s) => (s as TextSpan).text ?? '').join();
    expect(txt.contains('سلام'), isTrue);
    expect(txt.contains('<b>'), isFalse);
    expect(txt.contains('خط۲'), isTrue);
  });

  testWidgets('متن بلند داخل طرح اسکرول می‌شود و دکمهٔ × پنجره را می‌بندد',
      (tester) async {
    var presented = 0;
    const close = ValueKey('school-popup-close');
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: ElevatedButton(
            onPressed: () => showDialog(
              context: ctx,
              barrierDismissible: false,
              builder: (d) => ManagerPopupDialog(
                popup: ManagerPopup(
                  title: 'پیام مدیر',
                  content: List.filled(400, 'متن ').join(),
                  contentFormat: 'plain',
                  version: 'v1',
                ),
                onDismiss: () => Navigator.of(d).pop(),
                onPresented: () => presented++,
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(close), findsOneWidget);
    expect(presented, 1);
    expect(
        tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position
            .maxScrollExtent,
        greaterThan(0));
    expect(tester.takeException(), isNull);

    await tester.tapAt(const Offset(5, 5));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(close), findsOneWidget);

    await tester.tap(find.byKey(close));
    await tester.pumpAndSettle();
    expect(find.byKey(close), findsNothing);
  });
}
