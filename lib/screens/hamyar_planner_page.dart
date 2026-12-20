import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import 'hamyar_plan.dart';

String hamyarDateLabel(DateTime date) {
  final jalali = Jalali.fromDateTime(date);
  return hamyarFa('${jalali.day} ${jalali.formatter.mN}');
}

class _GoalFields {
  final title = TextEditingController();
  final minutes = TextEditingController(text: '۴۰');
  int lastDay = 6;
  bool hard = false;

  void dispose() {
    title.dispose();
    minutes.dispose();
  }
}

class HamyarPlannerPage extends StatefulWidget {
  const HamyarPlannerPage(
      {super.key, required this.today, required this.tasks});

  final DateTime today;
  final List<HamyarTask> tasks;

  @override
  State<HamyarPlannerPage> createState() => _HamyarPlannerPageState();
}

class _HamyarPlannerPageState extends State<HamyarPlannerPage> {
  final _form = GlobalKey<FormState>();
  final _daily = TextEditingController(text: '۳۰');
  final _goals = [_GoalFields()];
  HamyarDraft? _draft;

  @override
  void dispose() {
    _daily.dispose();
    for (final goal in _goals) {
      goal.dispose();
    }
    super.dispose();
  }

  String? _validateMinutes(String? input, int max) {
    final value = hamyarNumber(input);
    if (value == null || value < 5 || value > max) {
      return 'زمان را از ۵ تا ${hamyarFa(max)} دقیقه وارد کن.';
    }
    return null;
  }

  void _preview() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final draft = hamyarDraft(
      now: widget.today,
      minutesPerDay: hamyarNumber(_daily.text)!,
      existing: widget.tasks,
      goals: [
        for (final goal in _goals)
          HamyarGoal(goal.title.text.trim(), hamyarNumber(goal.minutes.text)!,
              goal.lastDay, goal.hard),
      ],
    );
    setState(() => _draft = draft);
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
            title: Text(draft == null ? 'ساخت برنامه' : 'پیشنهاد همیار')),
        body: draft == null
            ? Form(
                key: _form,
                child: SingleChildScrollView(
                  key: const ValueKey('goals-form'),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                          'برای ۷ روز آینده برنامه بساز. زمان امتحان یا تحویل را به‌عنوان آخرین روز مرور یا تمرین انتخاب کن.'),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _daily,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'وقت آزاد در هر روز (دقیقه)'),
                        validator: (value) => _validateMinutes(value, 240),
                      ),
                      const SizedBox(height: 16),
                      for (var i = 0; i < _goals.length; i++)
                        _goalCard(_goals[i], i),
                      if (_goals.length < 4)
                        OutlinedButton.icon(
                          onPressed: () =>
                              setState(() => _goals.add(_GoalFields())),
                          icon: const Icon(Icons.add),
                          label: const Text('یک درس یا تمرین دیگر'),
                        ),
                      const SizedBox(height: 8),
                      FilledButton(
                          onPressed: _preview,
                          child: const Text('پیشنهاد برنامه را ببین')),
                    ],
                  ),
                ),
              )
            : ListView(
                key: const ValueKey('goals-preview'),
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                      'کارهای قبلی دست‌نخورده می‌مانند. تا تأیید نکنی، کار تازه‌ای ذخیره نمی‌شود.'),
                  const SizedBox(height: 12),
                  if (draft.sessions.isEmpty)
                    const Text('تا موعد انتخاب‌شده وقت آزاد کافی نیست.'),
                  for (final goal in draft.unplanned)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(
                            '${goal.title}: ${hamyarFa(goal.minutes)} دقیقه جا نشد'),
                        subtitle: const Text(
                            'برای جا دادن این بخش، زمان آزاد یا آخرین روز را تغییر بده.'),
                      ),
                    ),
                  for (final task in draft.sessions)
                    ListTile(
                      title: Text(task.title),
                      subtitle: Text(
                          '${hamyarDateLabel(task.day)} · ${hamyarFa(task.minutes)} دقیقه'),
                    ),
                  const SizedBox(height: 8),
                  if (draft.sessions.isNotEmpty)
                    FilledButton(
                      onPressed: () => Navigator.pop(context, draft.sessions),
                      child: Text(draft.unplanned.isEmpty
                          ? 'تأیید و افزودن به برنامه'
                          : 'فقط بخش‌های جا شده را اضافه کن'),
                    ),
                  OutlinedButton(
                    onPressed: () => setState(() => _draft = null),
                    child: const Text('تغییر زمان و هدف‌ها'),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _goalCard(_GoalFields goal, int index) => Card(
        key: ObjectKey(goal),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('هدف ${hamyarFa(index + 1)}'),
                  if (_goals.length > 1)
                    IconButton(
                      tooltip: 'حذف این هدف از پیش‌نویس',
                      onPressed: () {
                        setState(() => _goals.remove(goal));
                        WidgetsBinding.instance
                            .addPostFrameCallback((_) => goal.dispose());
                      },
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              TextFormField(
                controller: goal.title,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'درس و کاری که می‌خواهی انجام بدهی',
                  hintText: 'مثلاً ریاضی: حل تمرین‌های کسر',
                ),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? 'کار درسی را بنویس.' : null,
              ),
              TextFormField(
                controller: goal.minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'زمان لازم برای کل کار (دقیقه)'),
                validator: (value) => _validateMinutes(value, 480),
              ),
              DropdownButtonFormField<int>(
                value: goal.lastDay,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'آخرین روز برای این کار'),
                items: [
                  for (var i = 0; i < 7; i++)
                    DropdownMenuItem(
                        value: i,
                        child: Text(i == 0
                            ? 'امروز'
                            : hamyarDateLabel(hamyarDay(widget.today, i)))),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => goal.lastDay = value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('این درس برایم سخت است'),
                value: goal.hard,
                onChanged: (value) => setState(() => goal.hard = value),
              ),
            ],
          ),
        ),
      );
}
