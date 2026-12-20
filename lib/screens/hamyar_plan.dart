import 'dart:convert';
import 'dart:math' as math;

/// Used only to separate local plans, never to authorize access to a school.
String? hamyarStorageKey({
  required String? token,
  required String baseUrl,
  required String tenant,
}) {
  if (token == null) return null;
  final parts = token.split('.');
  if (parts.length != 3) return null;
  try {
    final payload = jsonDecode(utf8.decode(base64Url.decode(
      base64Url.normalize(parts[1]),
    )));
    final id = payload is Map ? payload['user_id'] : null;
    if (id is! int && id is! String) return null;
    final user = id.toString().trim();
    if (user.isEmpty) return null;
    return 'hamyar.plan.v1.${jsonEncode([baseUrl, tenant, user])}';
  } on FormatException {
    return null;
  }
}

DateTime hamyarDay(DateTime date, [int offset = 0]) =>
    DateTime(date.year, date.month, date.day + offset);

class HamyarTask {
  const HamyarTask({
    required this.title,
    required this.day,
    required this.minutes,
    this.important = false,
    this.done = false,
  });

  factory HamyarTask.fromJson(Map<String, dynamic> json) => HamyarTask(
        title: json['title'] as String,
        day: hamyarDay(DateTime.parse(json['day'] as String)),
        minutes: json['minutes'] as int,
        important: json['important'] as bool,
        done: json['done'] as bool,
      );

  final String title;
  final DateTime day;
  final int minutes;
  final bool important;
  final bool done;

  Map<String, dynamic> toJson() => {
        'title': title,
        'day': day.toIso8601String().split('T').first,
        'minutes': minutes,
        'important': important,
        'done': done,
      };

  HamyarTask onDay(DateTime value) => HamyarTask(
        title: title,
        day: hamyarDay(value),
        minutes: minutes,
        important: important,
        done: done,
      );

  HamyarTask withDone(bool value) => HamyarTask(
        title: title,
        day: day,
        minutes: minutes,
        important: important,
        done: value,
      );
}

/// Accepts Persian, Arabic and ASCII digits in numeric fields.
int? hamyarNumber(String? value) {
  var input = (value ?? '').trim();
  for (var i = 0; i < 10; i++) {
    input = input.replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i');
    input = input.replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
  }
  return RegExp(r'^[0-9]+$').hasMatch(input) ? int.tryParse(input) : null;
}

class HamyarGoal {
  const HamyarGoal(this.title, this.minutes, this.lastDay, this.hard);

  final String title;
  final int minutes;
  // Offset from today, inclusive. UI supplies values from 0 to 6.
  final int lastDay;
  final bool hard;
}

class HamyarDraft {
  const HamyarDraft(this.sessions, this.unplanned);

  final List<HamyarTask> sessions;
  final List<HamyarGoal> unplanned;
}

/// Allocates seven days without modifying previously saved work. On an equal
/// deadline a difficult goal goes first. Existing work counts against capacity.
HamyarDraft hamyarDraft({
  required DateTime now,
  required int minutesPerDay,
  required List<HamyarGoal> goals,
  required List<HamyarTask> existing,
}) {
  final today = hamyarDay(now);
  final free = [for (var i = 0; i < 7; i++) minutesPerDay];
  for (var day = 0; day < free.length; day++) {
    final date = hamyarDay(today, day);
    for (final task in existing) {
      if (task.day == date ||
          (day == 0 && !task.done && task.day.isBefore(today))) {
        free[day] -= task.minutes;
      }
    }
  }
  final order = List<int>.generate(goals.length, (i) => i)
    ..sort((a, b) {
      final first = goals[a];
      final second = goals[b];
      final deadline = first.lastDay.compareTo(second.lastDay);
      if (deadline != 0) return deadline;
      if (first.hard != second.hard) return first.hard ? -1 : 1;
      return a.compareTo(b);
    });
  final byDay = List.generate(7, (_) => <HamyarTask>[]);
  final unplanned = <HamyarGoal>[];
  for (final index in order) {
    final goal = goals[index];
    var left = goal.minutes;
    var part = 0;
    final allocate = <({int day, int duration})>[];
    for (var day = 0;
        day <= goal.lastDay && day < free.length && left > 0;
        day++) {
      while (free[day] > 0 && left > 0) {
        final duration = math.min(20, math.min(free[day], left));
        free[day] -= duration;
        left -= duration;
        allocate.add((day: day, duration: duration));
      }
    }
    for (final session in allocate) {
      part++;
      byDay[session.day].add(HamyarTask(
        title: goal.title +
            (allocate.length > 1 ? ' — بخش ${hamyarFa(part)}' : ''),
        day: hamyarDay(today, session.day),
        minutes: session.duration,
        important: goal.hard || goal.lastDay <= 1,
      ));
    }
    if (left > 0) {
      unplanned.add(HamyarGoal(goal.title, left, goal.lastDay, goal.hard));
    }
  }
  return HamyarDraft(byDay.expand((day) => day).toList(), unplanned);
}

String hamyarFa(Object value) => value.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
    );

/// Include unfinished work from previous days so it doesn't silently disappear.
List<int> hamyarTaskOrder(List<HamyarTask> tasks, DateTime now,
    {required bool week}) {
  final today = hamyarDay(now);
  final end = hamyarDay(today, week ? 7 : 1);
  return [
    for (var i = 0; i < tasks.length; i++)
      if (tasks[i].day.isBefore(end) &&
          (!tasks[i].done || !tasks[i].day.isBefore(today)))
        i,
  ]..sort((a, b) {
      final first = tasks[a];
      final second = tasks[b];
      if (first.done != second.done) return first.done ? 1 : -1;
      final byDate = first.day.compareTo(second.day);
      if (byDate != 0) return byDate;
      if (first.important != second.important) return first.important ? -1 : 1;
      return a.compareTo(b);
    });
}
