typedef Json = Map<String, dynamic>;

enum Track { experimental, math, humanities, art, languages }

enum CityRule { flexible, preferNearby, localOnly }

enum Level { unknown, weak, newTopic, ready }

enum Activity { study, workedExample, written, test, recall }

enum Result { noTime, confused, independent }

DateTime dayOf(DateTime date, [int offset = 0]) =>
    DateTime(date.year, date.month, date.day + offset);
DateTime atMinute(DateTime date, int minute) =>
    DateTime(date.year, date.month, date.day, minute ~/ 60, minute % 60);

class Goal {
  const Goal(this.name, this.track);
  final String name;
  final Track? track;
  Json toJson() => {'name': name, 'track': track?.name};
  factory Goal.fromJson(Json j) => Goal(j['name'] as String,
      j['track'] == null ? null : Track.values.byName(j['track'] as String));
}

class Window {
  const Window(this.day, this.start, this.end);
  final DateTime day;
  final int start, end;
  Json toJson() => {'d': day.toIso8601String(), 'a': start, 'b': end};
  factory Window.fromJson(Json j) =>
      Window(DateTime.parse(j['d'] as String), j['a'] as int, j['b'] as int);
}

class Deadline {
  const Deadline(this.topic, this.at, {this.mock = false});
  final String topic;
  final DateTime at;
  final bool mock;
  Json toJson() => {'t': topic, 'at': at.toIso8601String(), 'mock': mock};
  factory Deadline.fromJson(Json j) =>
      Deadline(j['t'] as String, DateTime.parse(j['at'] as String),
          mock: j['mock'] as bool);
}

class KonkurProfile {
  const KonkurProfile(
      {required this.grade,
      required this.schoolTrack,
      this.goals = const [],
      this.city = '',
      this.cityRule = CityRule.flexible,
      this.windows = const [],
      this.school = const [],
      this.deadlines = const [],
      this.current = const [],
      this.levels = const {},
      this.sources = const {}});
  final int grade;
  final Track schoolTrack;
  final List<Goal> goals;
  final String city;
  final CityRule cityRule;
  final List<Window> windows, school;
  final List<Deadline> deadlines;
  final List<String> current;
  final Map<String, Level> levels;
  final Map<String, String> sources;

  bool get canUseGoalTrack =>
      goals.isNotEmpty && goals.every((goal) => goal.track == schoolTrack);

  Json toJson() => {
        'grade': grade,
        'track': schoolTrack.name,
        'goals': [for (final goal in goals) goal.toJson()],
        'city': city,
        'rule': cityRule.name,
        'free': [for (final w in windows) w.toJson()],
        'school': [for (final w in school) w.toJson()],
        'exams': [for (final e in deadlines) e.toJson()],
        'current': current,
        'levels': levels.map((id, level) => MapEntry(id, level.name)),
        'sources': sources,
      };

  factory KonkurProfile.fromJson(Json j) => KonkurProfile(
        grade: j['grade'] as int,
        schoolTrack: Track.values.byName(j['track'] as String),
        goals: (j['goals'] as List).cast<Json>().map(Goal.fromJson).toList(),
        city: j['city'] as String,
        cityRule: CityRule.values.byName(j['rule'] as String),
        windows: (j['free'] as List).cast<Json>().map(Window.fromJson).toList(),
        school:
            (j['school'] as List).cast<Json>().map(Window.fromJson).toList(),
        deadlines:
            (j['exams'] as List).cast<Json>().map(Deadline.fromJson).toList(),
        current: (j['current'] as List).cast<String>(),
        sources: (j['sources'] as Json? ?? const <String, dynamic>{})
            .cast<String, String>(),
        levels: (j['levels'] as Json)
            .map((id, v) => MapEntry(id, Level.values.byName(v as String))),
      );
}

class Session {
  const Session(
      this.topic, this.activity, this.start, this.minutes, this.reason,
      {this.deadline, this.earliest, this.afterTopic});
  final String topic;
  final Activity activity;
  final DateTime start;
  final int minutes;
  final String reason;
  final DateTime? deadline, earliest;
  final String? afterTopic;
  DateTime get end => start.add(Duration(minutes: minutes));
  Json toJson() => {
        't': topic,
        'a': activity.name,
        'start': start.toIso8601String(),
        'm': minutes,
        'why': reason,
        'by': deadline?.toIso8601String(),
        'earliest': earliest?.toIso8601String(),
        'afterTopic': afterTopic
      };
  factory Session.fromJson(Json j) => Session(
      j['t'] as String,
      Activity.values.byName(j['a'] as String),
      DateTime.parse(j['start'] as String),
      j['m'] as int,
      j['why'] as String,
      deadline: j['by'] == null ? null : DateTime.parse(j['by'] as String),
      earliest: j['earliest'] == null
          ? null
          : DateTime.parse(j['earliest'] as String),
      afterTopic: j['afterTopic'] as String?);
}

class Feedback {
  const Feedback(this.session, this.result, this.correct, this.total, this.at);
  final Session session;
  final Result result;
  final int correct, total;
  final DateTime at;
  Json toJson() => {
        'session': session.toJson(),
        'result': result.name,
        'correct': correct,
        'total': total,
        'at': at.toIso8601String()
      };
  factory Feedback.fromJson(Json j) => Feedback(
      Session.fromJson(j['session'] as Json),
      Result.values.byName(j['result'] as String),
      j['correct'] as int,
      j['total'] as int,
      DateTime.parse(j['at'] as String));
}
