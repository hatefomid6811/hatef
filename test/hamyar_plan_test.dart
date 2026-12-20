import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/screens/hamyar_plan.dart';
import 'package:hatef_mobile/screens/hamyar_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _fakeToken(Map<String, dynamic> payload) =>
    'header.${base64Url.encode(utf8.encode(jsonEncode(payload)))}.signature';

String? _scope(String? token, String tenant) => hamyarStorageKey(
      token: token,
      baseUrl: 'https://example.test',
      tenant: tenant,
    );

void main() {
  test('local plans are isolated by account and school, not token lifetime', () {
    final token = _fakeToken({'user_id': 1, 'exp': 123});
    final key = _scope(token, 'school-a');
    expect(key, isNotNull);
    expect(_scope(_fakeToken({'user_id': 1, 'exp': 456}), 'school-a'), key);
    expect(_scope(_fakeToken({'user_id': 2}), 'school-a'), isNot(key));
    expect(_scope(token, 'school-b'), isNot(key));
    expect(_scope(_fakeToken({'exp': 123}), 'school-a'), isNull);
    expect(_scope('not-a-jwt', 'school-a'), isNull);
    expect(_scope('header.%.signature', 'school-a'), isNull);
  });

  test('today and week retain overdue work and prioritize within a day', () {
    final today = DateTime(2026, 12, 29);
    HamyarTask task(int offset, {bool important = false, bool done = false}) =>
        HamyarTask(
          title: 'تمرین',
          day: hamyarDay(today, offset),
          minutes: 20,
          important: important,
          done: done,
        );
    final tasks = [
      task(0),
      task(6),
      task(0, important: true),
      task(7),
      task(-1),
      task(-1, done: true),
      task(0, done: true),
    ];
    expect(hamyarTaskOrder(tasks, today, week: false), [4, 2, 0, 6]);
    expect(hamyarTaskOrder(tasks, today, week: true), [4, 2, 0, 1, 6]);
    final completed = HamyarTask.fromJson(tasks[1].withDone(true).toJson());
    expect(completed.day, DateTime(2027, 1, 4));
    expect(completed.done, isTrue);
  });

  testWidgets('adding and completing a task survives reopening', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final key = _scope(_fakeToken({'user_id': 1}), 'school-a')!;
    Widget page(String key) => MaterialApp(
          home: Scaffold(body: HamyarScreen(storageKey: key)),
        );

    Future<void> reveal(Finder target) async {
      await tester.scrollUntilVisible(
        target,
        150,
        scrollable: find.descendant(
          of: find.byKey(const PageStorageKey('hamyar-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
    }

    final addTask = find.text('افزودن دستی کار درسی');
    final taskCheckbox = find.byType(Checkbox);
    await tester.pumpWidget(page(key));
    await tester.pumpAndSettle();
    await reveal(addTask);
    await tester.tap(addTask);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'تمرین ریاضی');
    await tester.enterText(find.byType(TextFormField).last, '۲۵');
    await tester.ensureVisible(find.text('ذخیره'));
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    await reveal(taskCheckbox);
    expect(find.text('تمرین ریاضی'), findsOneWidget);
    await tester.tap(taskCheckbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(taskCheckbox).value, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(page(key));
    await tester.pumpAndSettle();
    await reveal(taskCheckbox);
    expect(find.text('تمرین ریاضی'), findsOneWidget);
    expect(tester.widget<Checkbox>(taskCheckbox).value, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(page(_scope(_fakeToken({'user_id': 2}), 'school-a')!));
    await tester.pumpAndSettle();
    await reveal(addTask);
    expect(find.text('تمرین ریاضی'), findsNothing);
    expect(taskCheckbox, findsNothing);
  });
}
