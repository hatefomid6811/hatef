import 'package:flutter_test/flutter_test.dart';
import '../lib/features/konkur/konkur_catalog.dart';
import '../lib/features/konkur/konkur_follow_up.dart';
import '../lib/features/konkur/konkur_planner.dart';
import '../lib/features/konkur/konkur_profile.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);
  final today = dayOf(now);
  final tomorrow = dayOf(now, 1);
  const sourceTopic = 'ریاضی — تابع';

  test('exams and weaker topics lead; never book a school block or buffer', () {
    final draft = buildDraft(
        KonkurProfile(
          grade: 11,
          schoolTrack: Track.experimental,
          windows: [Window(today, 960, 1080)],
          school: [Window(today, 960, 990)],
          deadlines: [
            Deadline('neuron', atMinute(today, 1065)),
            Deadline('purity', atMinute(today, 1065))
          ],
          levels: const {'purity': Level.weak},
          current: const [sourceTopic],
        ),
        now);
    expect(draft.sessions.map((s) => s.topic), ['purity', 'neuron']);
    expect(draft.sessions.first.start, atMinute(today, 990));
    expect(draft.sessions.last.end, atMinute(today, 1060));
    expect(draft.sessions.every((s) => !s.end.isAfter(s.deadline!)), isTrue);
    expect(draft.unplaced.single, contains(sourceTopic));
  });

  test('a school or mock exam is optional and uncovered topics are not scored',
      () {
    final draft = buildDraft(
        KonkurProfile(
          grade: 12,
          schoolTrack: Track.math,
          windows: [Window(tomorrow, 960, 1020)],
          current: const [sourceTopic],
        ),
        now);
    expect(draft.sessions.single.activity, Activity.study);
    expect(dayOf(draft.sessions.single.start), tomorrow);
  });

  test('a supported prerequisite precedes its dependent session', () {
    final draft = buildDraft(
        KonkurProfile(
          grade: 11,
          schoolTrack: Track.experimental,
          windows: [Window(tomorrow, 960, 1020)],
          current: const ['synapse'],
          levels: const {'synapse': Level.newTopic},
        ),
        now);
    expect(draft.sessions.map((s) => s.topic), ['neuron', 'synapse']);
    expect(draft.sessions.last.start, draft.sessions.first.end);
  });

  test('no time proposes a shorter session before the original deadline', () {
    final deadline = atMinute(tomorrow, 995);
    final session = Session(
        'purity', Activity.written, atMinute(today, 600), 35, '',
        deadline: deadline);
    final feedback = Feedback(session, Result.noTime, 0, 0, now);
    final p = KonkurProfile(
        grade: 11,
        schoolTrack: Track.experimental,
        windows: [Window(tomorrow, 960, 1020)]);
    final draft = buildDraft(p, now, history: [feedback]);
    expect(draft.sessions.single.minutes, 15);
    expect(draft.sessions.single.activity, Activity.written);
    expect(draft.sessions.single.end.isAfter(deadline), isFalse);
    expect(draft.scheduledFeedback, [feedback]);
  });

  test('confusion needs both the prerequisite and retry, or neither is applied',
      () {
    final feedback = Feedback(
        Session('synapse', Activity.test, atMinute(today, 600), 20, ''),
        Result.confused,
        0,
        0,
        now);
    KonkurProfile profile(int end) => KonkurProfile(
        grade: 11,
        schoolTrack: Track.experimental,
        windows: [Window(today, 960, end)]);
    final full = buildDraft(profile(1020), now, history: [feedback]);
    expect(full.sessions.map((s) => s.topic), ['neuron', 'synapse']);
    expect(full.sessions.map((s) => s.activity),
        [Activity.workedExample, Activity.test]);
    expect(full.scheduledFeedback, [feedback]);
    final short = buildDraft(profile(990), now, history: [feedback]);
    expect(short.sessions, isEmpty);
    expect(short.scheduledFeedback, isEmpty);
    expect(short.unplaced, isNotEmpty);
  });

  test(
      'only complete test answers produce spaced review; booked time is respected',
      () {
    final testSession =
        Session('purity', Activity.test, atMinute(today, 600), 20, '');
    const p0 = KonkurProfile(grade: 11, schoolTrack: Track.experimental);
    expect(
        feedbackNeeds(p0, Feedback(testSession, Result.independent, 1, 2, now))
            .single
            .activity,
        Activity.workedExample);
    final reviewDay = dayOf(now, 2);
    final booked =
        Session('neuron', Activity.test, atMinute(reviewDay, 960), 25, '');
    final p = KonkurProfile(
        grade: 11,
        schoolTrack: Track.experimental,
        windows: [Window(tomorrow, 960, 1020), Window(reviewDay, 960, 1020)]);
    final draft = buildDraft(p, now,
        occupied: [booked],
        only: feedbackNeeds(
            p, Feedback(testSession, Result.independent, 2, 2, now)));
    final review = draft.sessions.single;
    expect(review.activity, Activity.recall);
    expect(review.start, booked.end);
    expect(Session.fromJson(review.toJson()).earliest, reviewDay);
  });

  test(
      'unsupported work never gets an internal assessment, including old sessions',
      () {
    const p = KonkurProfile(grade: 12, schoolTrack: Track.humanities);
    final session =
        Session('purity', Activity.test, atMinute(today, 600), 20, '');
    final need =
        feedbackNeeds(p, Feedback(session, Result.independent, 2, 2, now))
            .single;
    expect(need.activity, Activity.study);
    expect(need.reason, contains('تسلط را ارزیابی نکرده'));
    expect(
        nextNeed(Feedback(session, Result.noTime, 0, 0, now), covered: false)
            .activity,
        Activity.study);
  });

  test('conflicting or unknown goal groups never add speculative workload', () {
    final draft = buildDraft(
        KonkurProfile(
          grade: 11,
          schoolTrack: Track.experimental,
          windows: [Window(today, 960, 1030)],
          goals: const [
            Goal('هدف اول', Track.experimental),
            Goal('هدف دوم', null)
          ],
        ),
        now);
    expect(draft.sessions, isEmpty);
    expect(draft.guidance.single, contains('دفترچه'));
  });

  test('covered material is matched to both school track and grade', () {
    const math = KonkurProfile(grade: 11, schoolTrack: Track.math);
    expect(topicFor(math, 'inverse_function'), isNotNull);
    expect(topicFor(math, 'tangent_slope'), isNull);
    expect(topicFor(math, 'neuron'), isNull);
  });

  test('catalog questions have valid answers and matching prerequisites', () {
    expect(catalog.length, topics.length);
    for (final topic in topics) {
      expect(topic.questions, isNotEmpty);
      for (final question in topic.questions) {
        expect(
            question.answer, inInclusiveRange(0, question.choices.length - 1));
      }
      if (topic.before != null) {
        expect(catalog[topic.before]?.grade, topic.grade);
        expect(catalog[topic.before]?.track, topic.track);
      }
    }
  });
}
