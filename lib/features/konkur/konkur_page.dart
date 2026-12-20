import 'dart:convert';

import 'package:flutter/material.dart' hide Feedback;
import 'package:shared_preferences/shared_preferences.dart';

import 'konkur_catalog.dart';
import 'konkur_planner.dart';
import 'konkur_profile.dart';
import 'konkur_profile_editor.dart';

class KonkurPage extends StatefulWidget {
  const KonkurPage({super.key, required this.scope});
  final String? scope;

  @override
  State<KonkurPage> createState() => _KonkurPageState();
}

class _KonkurPageState extends State<KonkurPage> {
  final _empty =
      const KonkurProfile(grade: 11, schoolTrack: Track.experimental);
  KonkurProfile? _profile;
  List<Session> _plan = [];
  List<Feedback> _history = [];
  List<DateTime> _applied = [];
  Draft? _draft;
  Feedback? _adjusting;
  bool _editing = false, _loading = true, _loadFailed = false, _saving = false;
  String get _key => 'konkur.v1.${widget.scope}';

  @override
  void initState() {
    super.initState();
    if (widget.scope == null) {
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (!mounted) return;
      if (raw == null) {
        setState(() {
          _loading = false;
          _loadFailed = false;
        });
        return;
      }
      final data = jsonDecode(raw) as Json;
      final profile = KonkurProfile.fromJson(data['profile'] as Json);
      final plan =
          (data['plan'] as List).cast<Json>().map(Session.fromJson).toList();
      final history = (data['history'] as List)
          .cast<Json>()
          .map(Feedback.fromJson)
          .toList();
      final applied =
          (data['applied'] as List).cast<String>().map(DateTime.parse).toList();
      setState(() {
        _profile = profile;
        _plan = plan;
        _history = history;
        _applied = applied;
        _loading = false;
        _loadFailed = false;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
    }
  }

  Future<bool> _save(
      {KonkurProfile? profile,
      List<Session>? plan,
      List<Feedback>? history,
      List<DateTime>? applied}) async {
    if (_saving || widget.scope == null) return false;
    setState(() => _saving = true);
    final nextProfile = profile ?? _profile!;
    final nextPlan = plan ?? _plan;
    final nextHistory = history ?? _history;
    final nextApplied = applied ?? _applied;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = await prefs.setString(
          _key,
          jsonEncode({
            'profile': nextProfile.toJson(),
            'plan': nextPlan.map((s) => s.toJson()).toList(),
            'history': nextHistory.map((f) => f.toJson()).toList(),
            'applied': nextApplied.map((d) => d.toIso8601String()).toList(),
          }));
      if (!ok) throw StateError('Local write failed');
      if (!mounted) return false;
      setState(() {
        _profile = nextProfile;
        _plan = nextPlan;
        _history = nextHistory;
        _applied = nextApplied;
        _draft = null;
        _adjusting = null;
        _editing = false;
      });
      return true;
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('ذخیره انجام نشد؛ دوباره امتحان کن.')));
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Feedback? _feedback(Session s) {
    for (final f in _history.reversed) {
      if (f.session.start == s.start &&
          f.session.topic == s.topic &&
          f.session.activity == s.activity) return f;
    }
    return null;
  }

  List<Feedback> get _pending {
    final latest = <String, Feedback>{};
    for (final f in _history) {
      latest[f.session.topic] = f;
    }
    return latest.values
        .where((f) => !_applied.contains(f.at))
        .toList()
        .reversed
        .toList();
  }

  void _propose([Feedback? feedback]) {
    final now = DateTime.now();
    final profile = _profile!;
    setState(() {
      _adjusting = feedback;
      final fixed = _plan
          .where((s) =>
              _feedback(s) != null ||
              (!s.start.isAfter(now) && s.end.isAfter(now)))
          .toList();
      _draft = feedback == null
          ? buildDraft(profile, now,
              history: _history,
              pending: _pending.reversed.toList(),
              occupied: fixed,
              unfinished: _plan.where((s) => !fixed.contains(s)).toList())
          : buildDraft(profile, now,
              occupied: _plan, only: feedbackNeeds(profile, feedback));
    });
  }

  Future<void> _confirm() async {
    final draft = _draft!;
    final adjustment = _adjusting;
    final now = DateTime.now();
    if (draft.sessions.any((s) => !s.start.isAfter(now))) {
      _propose(adjustment);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('زمان تغییر کرد؛ پیش‌نویس تازه را دوباره بررسی کن.')));
      return;
    }
    final plan = [
      ..._plan.where((s) =>
          adjustment != null ||
          _feedback(s) != null ||
          (!s.start.isAfter(now) && s.end.isAfter(now))),
      ...draft.sessions
    ]..sort((a, b) => a.start.compareTo(b.start));
    await _save(plan: plan, applied: [
      ..._applied,
      ...draft.scheduledFeedback.map((f) => f.at),
      if (adjustment != null && draft.unplaced.isEmpty) adjustment.at
    ]);
  }

  Future<void> _openSession(Session s) async {
    final topic = topicFor(_profile!, s.topic);
    final result = await showDialog<Feedback>(
        context: context,
        builder: (_) => _SessionDialog(
            session: s,
            topic: topic,
            source: _profile!.sources[s.topic],
            previous: _feedback(s)));
    if (!mounted || result == null) return;
    if (await _save(history: [..._history, result]) && mounted)
      _propose(result);
  }

  Widget _heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium));

  @override
  Widget build(BuildContext context) {
    if (widget.scope == null)
      return const Center(child: Text('برای استفاده، با حساب مدرسه وارد شو.'));
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_loadFailed)
      return Center(
          child: TextButton(
              onPressed: () {
                setState(() => _loading = true);
                _load();
              },
              child: const Text('خواندن دادهٔ محلی ناموفق بود؛ تلاش دوباره')));
    if (_editing)
      return KonkurProfileEditor(
          profile: _profile ?? _empty,
          onSave: (p) => _save(profile: p),
          onCancel: () => setState(() => _editing = false));
    final draft = _draft;
    final visiblePlan = _plan
        .where((s) =>
            _feedback(s) == null ||
            !dayOf(s.start).isBefore(dayOf(DateTime.now(), -6)))
        .toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('همیار برنامه‌ریزی کنکور',
          style: Theme.of(context).textTheme.titleLarge),
      const Text(
          'برنامه بر اساس وقت آزاد و موعدهایی که وارد می‌کنی ساخته می‌شود. تمرین داخلی فعلاً فقط برای چند مبحث از زیست و شیمی تجربی و حسابان ریاضی در پایه‌های یازدهم و دوازدهم آماده است؛ برای سایر مباحث از کتاب، جزوه یا منبع خودت استفاده کن. هاتف قبولی را پیش‌بینی نمی‌کند.'),
      const SizedBox(height: 12),
      OutlinedButton(
          onPressed: _saving ? null : () => setState(() => _editing = true),
          child: Text(_profile == null
              ? 'تنظیم هدف‌ها و وقت آزاد'
              : 'ویرایش هدف‌ها، مباحث و زمان‌ها')),
      if (_profile != null)
        FilledButton.tonal(
            onPressed: _saving ? null : () => _propose(),
            child: const Text('پیشنهاد برنامهٔ هفت‌روزه')),
      if (draft != null) ...[
        _heading(_adjusting == null
            ? 'پیش‌نویس برنامه'
            : 'پیشنهاد بعد از ثبت نتیجه'),
        Text(_adjusting == null
            ? 'با تأیید، جلسه‌های شروع‌نشده یا گذشتهٔ بدون نتیجه با این پیش‌نویس جایگزین می‌شوند. جلسهٔ در حال اجرا و نتیجه‌های ثبت‌شده حفظ می‌شوند.'
            : 'این پیشنهاد به برنامه اضافه می‌شود؛ زمان بقیهٔ جلسه‌ها عوض نمی‌شود.'),
        for (final line in draft.guidance)
          ListTile(
              dense: true, contentPadding: EdgeInsets.zero, title: Text(line)),
        for (final s in draft.sessions)
          ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(topicLabel(s.topic)),
              subtitle: Text(
                  '${sessionLabel(s)} · ${activityLabels[s.activity]}\n${s.reason}')),
        if (draft.unplaced.isNotEmpty) ...[
          _heading('جا نشده'),
          for (final message in draft.unplaced) Text(message),
        ],
        if (draft.sessions.isEmpty)
          const Text(
              'جلسه‌ای برای تأیید نیست. بازه‌ها، مباحث و موعدها را بررسی کن.'),
        FilledButton(
            onPressed: _saving ||
                    draft.sessions.isEmpty ||
                    (_adjusting != null && draft.unplaced.isNotEmpty)
                ? null
                : _confirm,
            child: Text(_adjusting == null
                ? 'تأیید پیش‌نویس'
                : 'تأیید و افزودن به برنامه')),
        TextButton(
            onPressed: _saving
                ? null
                : () => setState(() {
                      _draft = null;
                      _adjusting = null;
                    }),
            child: const Text('بستن پیشنهاد')),
      ],
      _heading('برنامهٔ تأییدشده'),
      if (visiblePlan.isEmpty) const Text('هنوز برنامه‌ای تأیید نشده است.'),
      for (final s in visiblePlan)
        ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(topicLabel(s.topic)),
            subtitle: Text(
                '${sessionLabel(s)} · ${activityLabels[s.activity]}\n${s.reason}${_feedback(s) == null ? '' : '\nنتیجه ثبت شد'}'),
            trailing: const Icon(Icons.chevron_left),
            onTap: _saving ? null : () => _openSession(s)),
      if (_pending.isNotEmpty) ...[
        _heading('پیگیری‌های بررسی‌نشده'),
        for (final f in _pending)
          OutlinedButton(
              onPressed: _saving ? null : () => _propose(f),
              child: Text('پیشنهاد بعدی: ${topicLabel(f.session.topic)}')),
      ],
    ]);
  }
}

class _SessionDialog extends StatefulWidget {
  const _SessionDialog(
      {required this.session,
      required this.topic,
      required this.source,
      required this.previous});
  final Session session;
  final Topic? topic;
  final String? source;
  final Feedback? previous;
  @override
  State<_SessionDialog> createState() => _SessionDialogState();
}

class _SessionDialogState extends State<_SessionDialog> {
  final _answers = <int, int>{};
  bool _showAnswers = false;
  Result? _result;
  static const _labels = {
    Result.noTime: 'وقت نشد',
    Result.confused: 'نفهمیدم یا در حل گیر کردم',
    Result.independent: 'مستقل حل کردم'
  };

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;
    final s = widget.session;
    final test = topic != null && s.activity == Activity.test;
    final supported = topic != null && s.activity != Activity.study;
    String resultLabel(Result result) => result != Result.independent
        ? _labels[result]!
        : !supported
            ? 'مطالعه انجام شد'
            : test
                ? 'بدون کمک پاسخ دادم'
                : 'خودم انجام دادم و با راهنما بررسی کردم';
    final canRecord =
        widget.previous == null && !s.start.isAfter(DateTime.now());
    final questions = s.activity == Activity.test
        ? topic?.questions ?? const <Question>[]
        : const <Question>[];
    final all = _answers.length == questions.length;
    final canSubmit = canRecord &&
        _result != null &&
        (_result != Result.independent || !test || all);
    return AlertDialog(
        scrollable: true,
        title: Text(topicLabel(s.topic)),
        content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.reason),
              const SizedBox(height: 8),
              if (!supported) ...[
                if (widget.source case final source?)
                  Text('منبع ثبت‌شده: $source'),
                const Text(
                    'از کتاب یا جزوه‌ات همین مبحث را بخوان. در پایان یک نکتهٔ اصلی و یک مورد نامفهوم را یادداشت کن. این جلسه ارزیابی تسلط ندارد.'),
              ],
              if (topic != null && supported) ...[
                Text(topic.source),
                const SizedBox(height: 8),
                if (s.activity == Activity.workedExample) ...[
                  Text(topic.summary),
                  Text(topic.example)
                ],
                if (s.activity == Activity.recall)
                  const Text(
                      'بدون نگاه به کتاب، نکتهٔ اصلی و یک مثال را از حافظه بنویس؛ سپس با منبع مقایسه کن.'),
                if (s.activity == Activity.written ||
                    s.activity == Activity.workedExample)
                  Text(topic.written),
                if (!test) ...[
                  const Text(
                      'نتیجهٔ این تمرین را خودت با راهنما بررسی می‌کنی؛ نمرهٔ خودکار ندارد.'),
                  TextButton(
                      onPressed: () =>
                          setState(() => _showAnswers = !_showAnswers),
                      child: Text(_showAnswers
                          ? 'پنهان‌کردن راهنمای بررسی'
                          : 'نمایش راهنمای بررسی')),
                  if (_showAnswers)
                    Text(s.activity == Activity.recall
                        ? topic.summary
                        : topic.rubric),
                ],
                for (var q = 0; q < questions.length; q++) ...[
                  Text(questions[q].prompt),
                  for (var c = 0; c < questions[q].choices.length; c++)
                    RadioListTile<int>(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: c,
                        groupValue: _answers[q],
                        title: Text(questions[q].choices[c]),
                        onChanged: !canRecord
                            ? null
                            : (v) => setState(() => _answers[q] = v!)),
                ],
              ],
              if (widget.previous case final previous?) ...[
                const SizedBox(height: 8),
                Text('نتیجه: ${resultLabel(previous.result)}'),
                if (previous.total > 0)
                  Text(
                      'پاسخ درست: ${fa(previous.correct)} از ${fa(previous.total)}'),
                if (test && previous.total > 0)
                  for (final q in questions) Text(q.why),
              ] else if (!canRecord)
                const Text('ثبت نتیجه از زمان شروع جلسه در دسترس است.')
              else
                DropdownButtonFormField<Result>(
                    isExpanded: true,
                    value: _result,
                    decoration:
                        const InputDecoration(labelText: 'نتیجهٔ این جلسه'),
                    items: [
                      for (final e in _labels.entries)
                        DropdownMenuItem(
                            value: e.key, child: Text(resultLabel(e.key)))
                    ],
                    onChanged: (v) => setState(() => _result = v)),
            ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('بستن')),
          if (canRecord)
            FilledButton(
                onPressed: !canSubmit
                    ? null
                    : () {
                        final scored =
                            test && all && _result == Result.independent;
                        var correct = 0;
                        if (scored)
                          for (var q = 0; q < questions.length; q++) {
                            if (_answers[q] == questions[q].answer) correct++;
                          }
                        Navigator.pop(
                            context,
                            Feedback(s, _result!, correct,
                                scored ? questions.length : 0, DateTime.now()));
                      },
                child: const Text('ثبت نتیجه')),
        ]);
  }
}
