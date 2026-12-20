import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/features/konkur/konkur_page.dart';
import '../lib/features/konkur/konkur_profile.dart';

void main() {
  Future<void> open(WidgetTester tester, String scope) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: KonkurPage(key: ValueKey(scope), scope: scope)),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'a draft is private to the page until confirmation; saved plan stays in its account',
      (tester) async {
    final tomorrow = dayOf(DateTime.now(), 1);
    final profile = KonkurProfile(
      grade: 11,
      schoolTrack: Track.math,
      current: const ['تابع'],
      sources: const {'تابع': 'کتاب درسی، تمرین ۳'},
      windows: [Window(tomorrow, 600, 660)],
    );
    const key = 'konkur.v1.student-a';
    SharedPreferences.setMockInitialValues({
      key: jsonEncode({
        'profile': profile.toJson(),
        'plan': [],
        'history': [],
        'applied': [],
      })
    });
    final prefs = await SharedPreferences.getInstance();
    List<dynamic> savedPlan() =>
        (jsonDecode(prefs.getString(key)!) as Json)['plan'] as List<dynamic>;

    await open(tester, 'student-a');
    await tester.tap(find.text('پیشنهاد برنامهٔ هفت‌روزه'));
    await tester.pumpAndSettle();
    expect(find.text('پیش‌نویس برنامه'), findsOneWidget);
    expect(savedPlan(), isEmpty);
    await tester.ensureVisible(find.text('تأیید پیش‌نویس'));
    await tester.tap(find.text('تأیید پیش‌نویس'));
    await tester.pumpAndSettle();
    expect(savedPlan(), hasLength(1));
    expect(find.text('تابع'), findsOneWidget);

    await open(tester, 'student-b');
    expect(find.text('تنظیم هدف‌ها و وقت آزاد'), findsOneWidget);
    expect(find.text('تابع'), findsNothing);
    expect(prefs.getString('konkur.v1.student-b'), isNull);

    await open(tester, 'student-a');
    expect(find.text('تابع'), findsOneWidget);
    await tester.tap(find.text('تابع'));
    await tester.pumpAndSettle();
    expect(find.text('منبع ثبت‌شده: کتاب درسی، تمرین ۳'), findsOneWidget);
    expect(find.text('ثبت نتیجه'), findsNothing);
  });
}
