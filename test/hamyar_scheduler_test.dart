import 'package:flutter_test/flutter_test.dart';

import '../lib/screens/hamyar_plan.dart';

void main() {
  final today = DateTime(2026, 12, 20);

  test('splits work into short sessions and accounts for saved tasks', () {
    final original = HamyarTask(title: 'ریاضی', day: today, minutes: 10);
    final tasks = [original];
    final draft = hamyarDraft(
      now: today,
      minutesPerDay: 35,
      goals: const [HamyarGoal('مرور کسرها', 50, 2, false)],
      existing: tasks,
    );
    expect(draft.sessions.map((task) => task.minutes), [20, 5, 20, 5]);
    expect(draft.sessions.map((task) => task.day), [
      today,
      today,
      hamyarDay(today, 1),
      hamyarDay(today, 1),
    ]);
    expect(draft.sessions.map((task) => task.title), [
      'مرور کسرها — بخش ۱',
      'مرور کسرها — بخش ۲',
      'مرور کسرها — بخش ۳',
      'مرور کسرها — بخش ۴',
    ]);
    expect(draft.unplanned, isEmpty);
    expect(tasks, [original]);
  });

  test('respects deadlines, prioritizes urgent work and reports overflow', () {
    final draft = hamyarDraft(
      now: today,
      minutesPerDay: 30,
      goals: const [
        HamyarGoal('تمرین ساده', 20, 0, false),
        HamyarGoal('مرور فردا', 10, 1, true),
        HamyarGoal('تمرین سخت', 25, 0, true),
      ],
      existing: [
        HamyarTask(title: 'عقب افتاده', day: hamyarDay(today, -1), minutes: 10)
      ],
    );
    expect(
        draft.sessions.map((task) => task.title), ['تمرین سخت', 'مرور فردا']);
    expect(draft.sessions.map((task) => task.minutes), [20, 10]);
    expect(draft.sessions.last.day, hamyarDay(today, 1));
    expect(draft.unplanned.map((goal) => goal.minutes), [5, 20]);
  });

  test('accepts local numerals and moving a task preserves its data', () {
    expect(hamyarNumber(' ۲٠ '), 20);
    expect(hamyarNumber('۲ دقیقه'), isNull);
    final moved =
        HamyarTask(title: 'درس', day: today, minutes: 20, important: true)
            .onDay(DateTime(2026, 12, 21, 16));
    expect(moved.day, hamyarDay(today, 1));
    expect(moved.title, 'درس');
    expect(moved.minutes, 20);
    expect(moved.important, isTrue);
  });
}
