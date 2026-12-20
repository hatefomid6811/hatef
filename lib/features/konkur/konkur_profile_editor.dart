import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'konkur_catalog.dart';
import 'konkur_profile.dart';

const trackLabels = {
  Track.experimental: 'تجربی',
  Track.math: 'ریاضی',
  Track.humanities: 'انسانی',
  Track.art: 'هنر',
  Track.languages: 'زبان',
};
const cityLabels = {
  CityRule.flexible: 'شهر محدود نیست',
  CityRule.preferNearby: 'ترجیحاً نزدیک',
  CityRule.localOnly: 'فقط شهر تعیین‌شده',
};
const levelLabels = {
  Level.unknown: 'نامشخص',
  Level.weak: 'ضعیف',
  Level.newTopic: 'تازه شروع کرده‌ام',
  Level.ready: 'آمادهٔ تمرین مستقل',
};
String fa(Object value) => value
    .toString()
    .replaceAllMapped(RegExp(r'[0-9]'), (m) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(m[0]!)]);
String dayLabel(DateTime day) {
  final f = Jalali.fromDateTime(day).formatter;
  return fa('${f.wN} ${f.d} ${f.mN}');
}

String clockLabel(int minutes) => fa(
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}');
int clockMinute(TimeOfDay time) => time.hour * 60 + time.minute;
String sessionLabel(Session s) =>
    '${dayLabel(s.start)}، ${clockLabel(s.start.hour * 60 + s.start.minute)} تا ${clockLabel(s.start.hour * 60 + s.start.minute + s.minutes)}';

class KonkurProfileEditor extends StatefulWidget {
  const KonkurProfileEditor(
      {super.key,
      required this.profile,
      required this.onSave,
      required this.onCancel});
  final KonkurProfile profile;
  final Future<bool> Function(KonkurProfile) onSave;
  final VoidCallback onCancel;
  @override
  State<KonkurProfileEditor> createState() => _KonkurProfileEditorState();
}

class _KonkurProfileEditorState extends State<KonkurProfileEditor> {
  late int _grade = widget.profile.grade;
  late Track _track = widget.profile.schoolTrack;
  late final _goals = [...widget.profile.goals];
  late CityRule _cityRule = widget.profile.cityRule;
  late final _city = TextEditingController(text: widget.profile.city);
  late final _free = widget.profile.windows
      .where((w) => !dayOf(w.day).isBefore(_today))
      .toList();
  late final _busy = widget.profile.school
      .where((w) => !dayOf(w.day).isBefore(_today))
      .toList();
  late final _exams = widget.profile.deadlines
      .where((e) => e.at.isAfter(DateTime.now()))
      .toList();
  late final _levels = {...widget.profile.levels};
  late final _sources = {...widget.profile.sources};
  late final _current = [...widget.profile.current];
  final _today = dayOf(DateTime.now());
  final _form = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void dispose() {
    _city.dispose();
    super.dispose();
  }

  Future<void> _addWindow(List<Window> list) async {
    final entry = await showDialog<Window>(
        context: context, builder: (_) => _SlotDialog(today: _today));
    if (mounted && entry != null) setState(() => list.add(entry));
  }

  Future<void> _addExam() async {
    final entry = await showDialog<Deadline>(
        context: context,
        builder: (_) => _SlotDialog(
            today: _today,
            examTopics: [..._covered.map((t) => t.id), ..._current]));
    if (mounted && entry != null) setState(() => _exams.add(entry));
  }

  Future<void> _addGoal() async {
    final goal = await showDialog<Goal>(
        context: context, builder: (_) => const _NamedDialog(goal: true));
    if (mounted && goal != null) setState(() => _goals.add(goal));
  }

  Future<void> _addTopic() async {
    final topic = await showDialog<Goal>(
        context: context, builder: (_) => const _NamedDialog());
    if (mounted && topic != null)
      setState(() {
        if (!_current.contains(topic.name) && !catalog.containsKey(topic.name))
          _current.add(topic.name);
      });
  }

  Iterable<Topic> get _covered =>
      topics.where((t) => t.track == _track && t.grade == _grade);

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok = await widget.onSave(KonkurProfile(
        grade: _grade,
        schoolTrack: _track,
        goals: [..._goals],
        city: _cityRule == CityRule.flexible ? '' : _city.text.trim(),
        cityRule: _cityRule,
        windows: [..._free],
        school: [..._busy],
        deadlines: [..._exams],
        current: [..._current],
        levels: {..._levels},
        sources: {..._sources}));
    if (mounted && !ok) setState(() => _saving = false);
  }

  Widget _heading(String title) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium));
  Widget _entry(String title, VoidCallback remove) => ListTile(
      dense: true,
      title: Text(title),
      trailing: IconButton(
          tooltip: 'حذف $title',
          onPressed: remove,
          icon: const Icon(Icons.close)));
  Widget _windows(String heading, List<Window> windows) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _heading(heading),
        for (final w in windows)
          _entry(
              '${dayLabel(w.day)}، ${clockLabel(w.start)} تا ${clockLabel(w.end)}',
              () => setState(() => windows.remove(w))),
        OutlinedButton(
            onPressed: () => _addWindow(windows),
            child: Text('افزودن $heading')),
      ]);

  @override
  Widget build(BuildContext context) => Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text('پروفایل برنامه‌ریزی',
            style: Theme.of(context).textTheme.titleLarge),
        const Text(
            'هدف‌ها اختیاری‌اند. ساعت آزاد و مباحث واقعی این هفته را وارد کن.'),
        _heading('پایه و رشتهٔ مدرسه'),
        DropdownButtonFormField<int>(
            value: _grade,
            items: [
              for (final grade in [11, 12])
                DropdownMenuItem(value: grade, child: Text(fa(grade)))
            ],
            onChanged: (value) => setState(() => _grade = value!)),
        DropdownButtonFormField<Track>(
            value: _track,
            items: [
              for (final t in trackLabels.entries)
                DropdownMenuItem(value: t.key, child: Text(t.value))
            ],
            onChanged: (value) => setState(() => _track = value!)),
        _heading('اولویت‌های انتخاب رشتهٔ دانشگاه'),
        const Text(
            'انتخاب اول را پیش از گزینه‌های دیگر اضافه کن. گروه آزمون را فقط اگر بررسی کرده‌ای مشخص کن.'),
        for (final goal in _goals)
          _entry(
              '${fa(_goals.indexOf(goal) + 1)}. ${goal.name} — ${trackLabels[goal.track] ?? 'گروه نامشخص'}',
              () => setState(() => _goals.remove(goal))),
        OutlinedButton(
            onPressed: _addGoal, child: const Text('افزودن انتخاب دانشگاهی')),
        DropdownButtonFormField<CityRule>(
            value: _cityRule,
            items: [
              for (final c in cityLabels.entries)
                DropdownMenuItem(value: c.key, child: Text(c.value))
            ],
            onChanged: (value) => setState(() => _cityRule = value!)),
        if (_cityRule != CityRule.flexible)
          TextFormField(
              controller: _city,
              maxLength: 60,
              decoration:
                  const InputDecoration(labelText: 'شهر یا محدودهٔ مجاز'),
              validator: (v) => v!.trim().isEmpty ? 'محدوده را بنویس.' : null),
        _windows('بازهٔ آزاد', _free),
        _windows('بازهٔ درسی یا تعهد ثابت', _busy),
        _heading('مباحث جاری و سطح خودارزیابی'),
        const Text('مباحث خارج از پوشش فقط با منبع خودت برنامه‌ریزی می‌شوند.'),
        for (final id in {
          ..._covered.map((t) => t.id),
          ..._current,
          ..._exams.map((e) => e.topic)
        }) ...[
          CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(topicLabel(id)),
              value: _current.contains(id),
              onChanged: (v) => setState(() {
                    if (v == true) {
                      _current.add(id);
                    } else {
                      _current.remove(id);
                    }
                  })),
          if (_current.contains(id) || _exams.any((e) => e.topic == id))
            DropdownButtonFormField<Level>(
                key: ValueKey('level:$id'),
                value: _levels[id] ?? Level.unknown,
                decoration: const InputDecoration(labelText: 'سطح فعلی'),
                items: [
                  for (final l in levelLabels.entries)
                    DropdownMenuItem(value: l.key, child: Text(l.value))
                ],
                onChanged: (v) => setState(() => _levels[id] = v!)),
          if ((_current.contains(id) || _exams.any((e) => e.topic == id)) &&
              !_covered.any((t) => t.id == id))
            TextFormField(
              key: ValueKey('source:$id'),
              initialValue: _sources[id],
              maxLength: 160,
              decoration: const InputDecoration(
                labelText: 'منبع این مبحث (اختیاری)',
                hintText: 'مثلاً کتاب درسی، ص ۴۵ و تمرین ۳',
              ),
              onChanged: (v) {
                final source = v.trim();
                if (source.isEmpty) {
                  _sources.remove(id);
                } else {
                  _sources[id] = source;
                }
              },
            ),
        ],
        OutlinedButton(
            onPressed: _addTopic,
            child: const Text('افزودن مبحث با منبع خودم')),
        _heading('امتحان مدرسه یا آزمون آزمایشی'),
        for (final e in _exams)
          _entry(
              '${topicLabel(e.topic)} · ${e.mock ? 'آزمایشی' : 'مدرسه'} · ${dayLabel(e.at)}، ${clockLabel(e.at.hour * 60 + e.at.minute)}',
              () => setState(() => _exams.remove(e))),
        OutlinedButton(
            onPressed: _addExam, child: const Text('ثبت موعد آزمون')),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('ذخیرهٔ پروفایل')),
        TextButton(
            onPressed: _saving ? null : widget.onCancel,
            child: const Text('انصراف')),
      ]));
}

class _NamedDialog extends StatefulWidget {
  const _NamedDialog({this.goal = false});
  final bool goal;
  @override
  State<_NamedDialog> createState() => _NamedDialogState();
}

class _NamedDialogState extends State<_NamedDialog> {
  final _text = TextEditingController();
  final _form = GlobalKey<FormState>();
  Track? _track;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.goal ? 'انتخاب دانشگاهی' : 'مبحث با منبع خودم'),
        content: Form(
            key: _form,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                  controller: _text,
                  maxLength: 80,
                  autofocus: true,
                  decoration: InputDecoration(
                      labelText: widget.goal
                          ? 'نام رشتهٔ دانشگاهی'
                          : 'نام درس و مبحث'),
                  validator: (v) =>
                      v!.trim().isEmpty ? 'نام را وارد کن.' : null),
              if (widget.goal)
                DropdownButtonFormField<Track?>(
                    value: _track,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<Track?>(
                          value: null, child: Text('گروه تأیید نشده')),
                      for (final t in trackLabels.entries)
                        DropdownMenuItem<Track?>(
                            value: t.key, child: Text(t.value))
                    ],
                    onChanged: (v) => setState(() => _track = v)),
            ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('انصراف')),
          FilledButton(
              onPressed: () {
                if (_form.currentState!.validate())
                  Navigator.pop(context, Goal(_text.text.trim(), _track));
              },
              child: const Text('افزودن'))
        ],
      );
}

class _SlotDialog extends StatefulWidget {
  const _SlotDialog({required this.today, this.examTopics});
  final DateTime today;
  final List<String>? examTopics;
  @override
  State<_SlotDialog> createState() => _SlotDialogState();
}

class _SlotDialogState extends State<_SlotDialog> {
  int _offset = 0;
  int _start = 16 * 60, _end = 17 * 60;
  bool _mock = false;
  String? _topic;
  String? _error;
  final _other = TextEditingController();
  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  Future<void> _pick(bool end) async {
    final m = end ? _end : _start;
    final t = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60));
    if (mounted && t != null)
      setState(() {
        if (end) {
          _end = clockMinute(t);
        } else {
          _start = clockMinute(t);
        }
      });
  }

  void _submit() {
    final day = dayOf(widget.today, _offset);
    if (widget.examTopics == null) {
      if (_end <= _start) {
        setState(() => _error = 'پایان باید بعد از شروع باشد.');
        return;
      }
      Navigator.pop(context, Window(day, _start, _end));
    } else {
      final id = _topic ?? _other.text.trim();
      final at = atMinute(day, _start);
      if (id.isEmpty || !at.isAfter(DateTime.now())) {
        setState(() => _error = 'مبحث و موعدی در آینده تعیین کن.');
        return;
      }
      Navigator.pop(context, Deadline(id, at, mock: _mock));
    }
  }

  @override
  Widget build(BuildContext context) {
    final exam = widget.examTopics != null;
    return AlertDialog(
        scrollable: true,
        title: Text(exam ? 'موعد آزمون' : 'بازهٔ زمانی'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<int>(
              value: _offset,
              isExpanded: true,
              items: [
                for (var i = 0; i < (exam ? 30 : 7); i++)
                  DropdownMenuItem(
                      value: i,
                      child: Text(
                          i == 0 ? 'امروز' : dayLabel(dayOf(widget.today, i))))
              ],
              onChanged: (v) => setState(() => _offset = v!)),
          TextButton(
              onPressed: () => _pick(false),
              child: Text(
                  '${exam ? 'زمان آزمون' : 'شروع'}: ${clockLabel(_start)}')),
          if (!exam)
            TextButton(
                onPressed: () => _pick(true),
                child: Text('پایان: ${clockLabel(_end)}')),
          if (exam) ...[
            DropdownButtonFormField<String?>(
                value: _topic,
                isExpanded: true,
                items: [
                  const DropdownMenuItem<String?>(
                      value: null, child: Text('مبحث دیگر')),
                  for (final id in widget.examTopics!.toSet())
                    DropdownMenuItem<String?>(
                        value: id,
                        child: Text(topicLabel(id),
                            overflow: TextOverflow.ellipsis))
                ],
                onChanged: (v) => setState(() => _topic = v)),
            if (_topic == null)
              TextField(
                  controller: _other,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: 'نام مبحث')),
            SwitchListTile(
                title: const Text('آزمون آزمایشی'),
                value: _mock,
                onChanged: (v) => setState(() => _mock = v)),
          ],
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('انصراف')),
          FilledButton(onPressed: _submit, child: const Text('افزودن'))
        ]);
  }
}
