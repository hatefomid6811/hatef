import 'dart:convert';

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

  HamyarTask withDone(bool value) => HamyarTask(
        title: title,
        day: day,
        minutes: minutes,
        important: important,
        done: value,
      );
}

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
