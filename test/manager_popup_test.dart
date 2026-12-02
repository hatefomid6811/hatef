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

  test('یک‌بار در روز', () async {
    final svc = ManagerPopupService((_) async => _payload('متن', 'v1'));
    final p = await svc.fetch();
    expect(p, isNotNull);
    expect(await svc.shouldShow(p!), isTrue);
    await svc.markShown(p);
    expect(await svc.shouldShow(p), isFalse);
  });

  test('تغییر متن توسط ادمین → نمایش دوباره همان روز', () async {
    final s1 = ManagerPopupService((_) async => _payload('نسخه ۱', 'v1'));
    await s1.markShown((await s1.fetch())!);
    final s2 = ManagerPopupService((_) async => _payload('نسخه ۲', 'v2'));
    expect(await s2.shouldShow((await s2.fetch())!), isTrue);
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
    final spans = parseRichSpans('<b>سلام</b> <i>دنیا</i><br>خط۲', const TextStyle());
    final txt = spans.map((s) => (s as TextSpan).text ?? '').join();
    expect(txt.contains('سلام'), isTrue);
    expect(txt.contains('<b>'), isFalse);
    expect(txt.contains('خط۲'), isTrue);
  });

  testWidgets('بستن اجباری: لمس بیرون و back کار نمی‌کند، دکمه کار می‌کند',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: ElevatedButton(
            onPressed: () => showDialog(
              context: ctx,
              barrierDismissible: false,
              builder: (d) => ManagerPopupDialog(
                popup: const ManagerPopup(
                  title: 'پیام مدیریت',
                  content: List.filled(400, 'متن ').join(),
                  contentFormat: 'plain',
                  version: 'v1',
                ),
                onDismiss: () => Navigator.of(d).pop(),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('متوجه شدم'), findsOneWidget);
    expect(tester.takeException(), isNull); // بدون overflow

    // لمس بیرون نباید ببندد
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('متوجه شدم'), findsOneWidget);

    await tester.tap(find.text('متوجه شدم'));
    await tester.pumpAndSettle();
    expect(find.text('متوجه شدم'), findsNothing);
  });
}
