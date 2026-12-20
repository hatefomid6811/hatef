import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/screens/hamyar_learning_page.dart';
import '../lib/screens/hamyar_lessons.dart';

void main() {
  test('each lesson has examples, valid choices and corrective feedback', () {
    for (final topic in hamyarTopics) {
      expect(topic.examples.length, greaterThanOrEqualTo(2));
      expect(topic.questions.length, greaterThanOrEqualTo(2));
      for (final question in topic.questions) {
        expect(question.feedback.length, question.options.length);
        expect(
            question.answer, inInclusiveRange(0, question.options.length - 1));
        for (var i = 0; i < question.options.length; i++) {
          if (i != question.answer) expect(question.feedback[i], isNotEmpty);
        }
      }
    }
  });

  testWidgets('opens examples, gets a hint, retries and sees the solution',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: HamyarLearningPage(practice: false, canPlan: true),
    ));
    Future<void> tapText(String text) async {
      final target = find.text(text);
      await tester.scrollUntilVisible(target, 160,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tapText('کسرهای مساوی');
    expect(find.text('مثال ۱'), findsOneWidget);
    expect(find.text('مثال ۲'), findsOneWidget);
    await tapText('حالا یک تمرین حل کنیم');
    await tapText('یک‌چهارم');
    expect(find.text('راهنمایی'), findsOneWidget);
    expect(find.text('سؤال بعدی'), findsNothing);
    await tapText('دوچهارم');
    expect(find.text('آفرین، درست است'), findsOneWidget);
    await tapText('سؤال بعدی');
    expect(find.text('سؤال ۲ از ۲'), findsOneWidget);
  });
}
