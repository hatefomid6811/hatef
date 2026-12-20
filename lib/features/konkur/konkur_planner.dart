import 'dart:math' as math;

import 'konkur_catalog.dart';
import 'konkur_follow_up.dart';
import 'konkur_profile.dart';

class Draft {
  const Draft(
      this.sessions, this.unplaced, this.guidance, this.scheduledFeedback);
  final List<Session> sessions;
  final List<String> unplaced, guidance;
  final List<Feedback> scheduledFeedback;
}

bool _eligible(KonkurProfile p, String id) => topicFor(p, id) != null;

List<Need> feedbackNeeds(KonkurProfile p, Feedback f) {
  final covered = _eligible(p, f.session.topic);
  final topic = covered ? catalog[f.session.topic] : null;
  final first = nextNeed(f, prerequisite: topic?.before, covered: covered);
  return [
    first,
    if (f.result == Result.confused && topic != null)
      Need(
          topic.id,
          f.session.activity == Activity.study
              ? Activity.written
              : f.session.activity,
          15,
          'بعد از نمونهٔ حل‌شده دوباره امتحان کن.',
          deadline: f.session.deadline,
          afterTopic: first.topic)
  ];
}

List<Need> _needs(KonkurProfile p, DateTime now, List<Feedback> history,
    List<Session> unfinished, Map<Feedback, List<Need>> followUps) {
  final latest = <String, Feedback>{};
  for (final f in history) {
    latest[f.session.topic] = f;
  }
  final office = <Need>[];
  final exams = p.deadlines.where((e) => e.at.isAfter(now)).toList()
    ..sort((a, b) {
      final d = a.at.compareTo(b.at);
      if (d != 0) return d;
      return (p.levels[b.topic] == Level.weak ? 1 : 0)
          .compareTo(p.levels[a.topic] == Level.weak ? 1 : 0);
    });
  final included = <String>{};
  final inserted = <String>{};
  void add(String id, Activity activity, int minutes, String reason,
      {DateTime? by}) {
    final before = _eligible(p, id) ? catalog[id]?.before : null;
    final prior = latest[before];
    final ready = prior == null
        ? p.levels[before] == Level.ready
        : prior.result == Result.independent &&
            prior.session.activity != Activity.study &&
            (prior.session.activity != Activity.test ||
                (prior.total > 0 && prior.correct == prior.total));
    final dependency = before != null && !ready ? before : null;
    if (dependency != null && inserted.add(dependency)) {
      office.add(Need(
          dependency, Activity.workedExample, 15, 'پیش‌نیاز ${topicLabel(id)}',
          deadline: by));
    }
    office.add(Need(id, activity, minutes, reason,
        deadline: by, afterTopic: dependency));
    inserted.add(id);
  }

  Activity choose(String id) {
    if (!_eligible(p, id)) return Activity.study;
    return switch (p.levels[id]) {
      Level.ready || Level.unknown || null => Activity.test,
      Level.weak || Level.newTopic => Activity.workedExample,
    };
  }

  for (final exam in exams) {
    if (!included.add(exam.topic)) continue;
    final supported = _eligible(p, exam.topic);
    final weak = p.levels[exam.topic] == Level.weak;
    add(
        exam.topic,
        !supported
            ? Activity.study
            : exam.mock && !weak && p.levels[exam.topic] == Level.ready
                ? Activity.test
                : Activity.written,
        35,
        exam.mock
            ? 'آمادگی برای آزمون آزمایشی ثبت‌شده'
            : weak
                ? 'امتحان مدرسه نزدیک است و این مبحث نیاز به تمرین دارد.'
                : 'آمادگی برای امتحان مدرسه',
        by: exam.at);
  }
  for (final entry in followUps.entries) {
    if (!included.add(entry.key.session.topic)) continue;
    office.addAll(entry.value);
    inserted.addAll(entry.value.map((n) => n.topic));
  }
  final planned = <(String, Activity)>{};
  final needsBeforeCarryover = office.map((n) => n.topic).toSet();
  for (final old in unfinished) {
    final activity = _eligible(p, old.topic) ? old.activity : Activity.study;
    if (!planned.add((old.topic, activity)) ||
        needsBeforeCarryover.contains(old.topic)) continue;
    included.add(old.topic);
    inserted.add(old.topic);
    office.add(Need(old.topic, activity, old.minutes, old.reason,
        deadline: old.deadline,
        earliest: old.earliest,
        afterTopic: old.afterTopic));
  }
  final current = [...p.current]..sort((a, b) =>
      (p.levels[b] == Level.weak ? 1 : 0)
          .compareTo(p.levels[a] == Level.weak ? 1 : 0));
  for (final id in current) {
    if (included.add(id)) {
      final activity = choose(id);
      final unknown = (p.levels[id] ?? Level.unknown) == Level.unknown;
      add(
          id,
          activity,
          20,
          activity == Activity.test && unknown
              ? 'سطح هنوز مشخص نیست؛ با چند سؤال کوتاه شروع کن.'
              : 'همگام با مدرسه؛ بر اساس سطح فعلی این مبحث.');
    }
  }
  if (p.canUseGoalTrack) {
    // One extra supported topic, not uncapped work or a claim about admission.
    for (final t in topics.where((t) => topicFor(p, t.id) != null)) {
      if (!included.add(t.id) || inserted.contains(t.id)) continue;
      add(t.id, choose(t.id), 20,
          'تمرین تکمیلیِ مسیر مشترک انتخاب‌های دانشگاهی.');
      break;
    }
  }
  return office;
}

Draft buildDraft(KonkurProfile p, DateTime now,
    {List<Feedback> history = const [],
    List<Session> unfinished = const [],
    List<Session> occupied = const [],
    List<Need>? only,
    List<Feedback>? pending}) {
  final latestPending = <String, Feedback>{};
  for (final f in pending ?? history) {
    latestPending[f.session.topic] = f;
  }
  final followUps = <Feedback, List<Need>>{
    for (final f in latestPending.values) f: feedbackNeeds(p, f),
  };
  final minutes = List.generate(7, (_) => List<bool>.filled(1440, false));
  for (var d = 0; d < 7; d++) {
    final date = dayOf(now, d);
    void mark(int start, int end, bool value) {
      for (var i = math.max(0, start); i < math.min(1440, end); i++) {
        minutes[d][i] = value;
      }
    }

    for (final w in p.windows.where((w) => dayOf(w.day) == date)) {
      mark(w.start, w.end, true);
    }
    for (final w in p.school.where((w) => dayOf(w.day) == date)) {
      mark(w.start, w.end, false);
    }
    if (d == 0) mark(0, now.hour * 60 + now.minute + 1, false);
    // Reserve the last sixth of usable time each day, BEFORE deducting fixed sessions.
    var reserve = (minutes[d].where((v) => v).length / 6).ceil();
    for (var i = 1439; i >= 0 && reserve > 0; i--) {
      if (minutes[d][i]) {
        minutes[d][i] = false;
        reserve--;
      }
    }
    for (final s in occupied) {
      if (dayOf(s.start) != date) continue;
      final start = s.start.hour * 60 + s.start.minute;
      mark(start, start + s.minutes, false);
    }
  }
  final sessions = <Session>[];
  final unplaced = <String>[];
  final ends = <String, DateTime>{};
  for (final s in occupied) {
    final lastEnd = ends[s.topic];
    if (lastEnd == null || lastEnd.isBefore(s.end)) ends[s.topic] = s.end;
  }
  final placedNeeds = <Need>{};
  final queue = only ?? _needs(p, now, history, unfinished, followUps);
  final groups = <Need, List<Need>>{
    for (final group in followUps.values)
      if (group.length > 1) group.first: group,
    if (only != null && only.length > 1) only.first: only,
  };
  bool place(Need n) {
    final dependencyEnd = ends[n.afterTopic];
    var placed = false;
    if (n.minutes > 0 && (n.afterTopic == null || dependencyEnd != null)) {
      for (var d = 0; d < 7 && !placed; d++) {
        final date = dayOf(now, d);
        var run = 0;
        for (var i = 0; i < 1440; i++) {
          final at = atMinute(date, i);
          if (!minutes[d][i] ||
              (n.earliest?.isAfter(at) ?? false) ||
              (dependencyEnd?.isAfter(at) ?? false)) {
            run = 0;
            continue;
          }
          if (++run < n.minutes) continue;
          final start = i + 1 - n.minutes;
          final s = Session(
              n.topic, n.activity, atMinute(date, start), n.minutes, n.reason,
              deadline: n.deadline,
              earliest: n.earliest,
              afterTopic: n.afterTopic);
          if (n.deadline != null && s.end.isAfter(n.deadline!)) break;
          minutes[d].fillRange(start, i + 1, false);
          ends[n.topic] = s.end;
          sessions.add(s);
          placedNeeds.add(n);
          placed = true;
          break;
        }
      }
    }
    if (!placed) {
      unplaced.add(
          '${topicLabel(n.topic)} — ${n.afterTopic != null && dependencyEnd == null ? 'پیش‌نیاز هنوز در برنامه جا نشده' : n.deadline != null ? 'بازهٔ کافی پیش از موعد پیدا نشد' : 'در بازه‌های آزاد این هفته جا نشد'}');
    }
    return placed;
  }

  for (var i = 0; i < queue.length; i++) {
    final first = queue[i];
    final group = groups[first];
    if (group == null) {
      place(first);
      continue;
    }
    final count = sessions.length;
    final endSnapshot = Map<String, DateTime>.of(ends);
    if (!group.every(place)) {
      // Keep a follow-up and its prerequisite together. Return reserved time
      // to the queue if the full recommendation cannot be scheduled.
      for (final s in sessions.skip(count)) {
        final day =
            List.generate(7, (d) => dayOf(now, d)).indexOf(dayOf(s.start));
        final start = s.start.hour * 60 + s.start.minute;
        minutes[day].fillRange(start, start + s.minutes, true);
      }
      sessions.removeRange(count, sessions.length);
      placedNeeds.removeAll(group);
      ends
        ..clear()
        ..addAll(endSnapshot);
      unplaced.add(
          '${topicLabel(group.last.topic)} — مرور و تلاش دوباره باید هر دو در برنامه جا شوند.');
    }
    i += group.length - 1;
  }
  sessions.sort((a, b) => a.start.compareTo(b.start));
  final guidance = <String>[
    if (p.goals.isEmpty)
      'هدف دانشگاه هنوز قطعی نیست؛ برنامه از مباحث مدرسه و موعدها شروع می‌شود.',
    if (p.goals.isNotEmpty && !p.canUseGoalTrack)
      'مسیر همهٔ هدف‌ها با رشتهٔ مدرسه یکسان یا تأییدشده نیست؛ فعلاً فقط تعهدات مدرسه و مرورهای قبلی. مسیر هدف را با مشاور و دفترچهٔ رسمی بررسی کن.',
    if (p.canUseGoalTrack && p.goals.length > 1)
      'برنامهٔ درسی ${p.goals.map((g) => g.name).join(' و ')} مشترک است؛ تفاوت واحدها و محیط کار را جداگانه با مشاور بررسی کن.',
    if (p.cityRule != CityRule.flexible)
      '${p.cityRule == CityRule.localOnly ? 'محدودیت قطعی شهر' : 'ترجیح نزدیکی'}: ${p.city}؛ این را هنگام بررسی گزینه‌های دانشگاه در نظر بگیر. روی ساعت مطالعه اثر ندارد.',
  ];
  return Draft(sessions, unplaced, guidance, [
    for (final entry in followUps.entries)
      if (entry.value.every(placedNeeds.contains)) entry.key,
  ]);
}
