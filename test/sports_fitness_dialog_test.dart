import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/modules/sports/fitness_dialog.dart';
import 'package:hatef_mobile/services/api_client.dart';
import 'package:shamsi_date/shamsi_date.dart';

const _tenant = 'fitness-test';

String _encoded(Object value) =>
    base64Url.encode(utf8.encode(jsonEncode(value)));
String _token(int account) =>
    'header.${_encoded({'user_id': account})}.signature';
String _key(int account) =>
    'sports_fitness_v1_${_encoded([_tenant, '$account'])}';

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.text('باز کردن'));
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, List<String> values) async {
  final fields = find.byType(TextField);
  for (var i = 0; i < values.length; i++) {
    await tester.enterText(fields.at(i), values[i]);
  }
  final confirm = find.text('تأیید');
  await tester.ensureVisible(confirm);
  await tester.tap(confirm);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await ApiClient.init();
    await ApiClient.setTenantId(_tenant, persist: false);
    ApiClient.token = null;
  });

  const host = MaterialApp(home: Scaffold(body: _Launcher()));

  testWidgets(
    'validates inputs, plots saved months and restores the latest reading',
    (tester) async {
      ApiClient.token = _token(1);
      const storage = FlutterSecureStorage();
      final jalali = Jalali.now();
      final month = jalali.year * 12 + jalali.month - 1;
      await storage.write(
        key: _key(1),
        value: jsonEncode({
          '${month - 1}': {'height': 170, 'weight': 68, 'age': 22},
        }),
      );
      await tester.pumpWidget(host);
      await _open(tester);
      expect(
        find.text('برای رسم خط، وزن را در ماه دیگری هم ثبت کنید.'),
        findsOneWidget,
      );

      await _enter(tester, ['۰', '۶۴', '۲۲']);
      expect(find.textContaining('قد را به سانتی‌متر'), findsOneWidget);

      await _enter(tester, ['۱۷۰', '۶۴٫۵', '۲۲']);
      expect(find.text('وزن ثبت‌شده: ۶۴٫۵ کیلوگرم'), findsOneWidget);
      expect(find.text('شاخص تودهٔ بدنی: ۲۲٫۳'), findsOneWidget);
      expect(find.text('ماه شمسی · وزن به کیلوگرم'), findsOneWidget);
      final saved = jsonDecode((await storage.read(key: _key(1)))!) as Map;
      expect(saved['$month']['weight'], 64.5);
      expect(saved['${month - 1}']['weight'], 68);

      await tester.ensureVisible(find.byTooltip('بستن'));
      await tester.tap(find.byTooltip('بستن'));
      await tester.pumpAndSettle();
      expect(find.byType(FitnessDialog), findsNothing);
      await _open(tester);
      expect(find.text('وزن ثبت‌شده: ۶۴٫۵ کیلوگرم'), findsOneWidget);

      // Opening on a different account never shows the first account's measurements.
      await tester.tap(find.byTooltip('بستن'));
      await tester.pumpAndSettle();
      ApiClient.token = _token(2);
      await _open(tester);
      expect(find.text('هنوز وزنی ثبت نشده است.'), findsOneWidget);
      expect(find.text('وزن ثبت‌شده: ۶۴٫۵ کیلوگرم'), findsNothing);
    },
  );

  testWidgets(
    'guest and teen reports do not save chart data or show adult ranges',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host);
      await _open(tester);
      await _enter(tester, ['۱۶۵', '۵۵', '۱۵']);
      expect(find.textContaining('برای افراد زیر ۲۰ سال'), findsOneWidget);
      expect(find.textContaining('بازهٔ تقریبی وزن'), findsNothing);
      expect(find.text('هنوز وزنی ثبت نشده است.'), findsOneWidget);
      expect(find.textContaining('وارد حساب خود شوید'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _Launcher extends StatelessWidget {
  const _Launcher();

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: () => showDialog<void>(
        context: context,
        builder: (_) => const FitnessDialog(),
      ),
      child: const Text('باز کردن'),
    ),
  );
}
