import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hamyar_plan.dart';

String _fa(Object value) => value.toString().replaceAllMapped(
      RegExp(r'[0-9]'),
      (match) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(match[0]!)],
    );

String _dateLabel(DateTime date) {
  final jalali = Jalali.fromDateTime(date);
  return _fa('${jalali.day} ${jalali.formatter.mN}');
}

class HamyarScreen extends StatefulWidget {
  const HamyarScreen({super.key, required this.storageKey});

  final String? storageKey;

  @override
  State<HamyarScreen> createState() => _HamyarScreenState();
}

class _HamyarScreenState extends State<HamyarScreen> {
  List<HamyarTask>? _tasks;
  bool _week = false;
  bool _loadFailed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.storageKey != null) _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(widget.storageKey!);
      final tasks = raw == null
          ? <HamyarTask>[]
          : (jsonDecode(raw) as List<dynamic>)
              .map((row) => HamyarTask.fromJson(row as Map<String, dynamic>))
              .toList();
      if (mounted) setState(() => _tasks = tasks);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _save(List<HamyarTask> next) async {
    if (_saving || _tasks == null) return;
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(
        widget.storageKey!,
        jsonEncode(next.map((task) => task.toJson()).toList()),
      );
      if (!saved) throw StateError('Unable to save study plan');
      if (mounted) setState(() => _tasks = next);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('برنامه ذخیره نشد. دوباره تلاش کن.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit(DateTime today, [int? index]) async {
    final task = await showDialog<HamyarTask>(
      context: context,
      builder: (_) => _TaskDialog(
        today: today,
        initial: index == null ? null : _tasks![index],
      ),
    );
    if (task == null || !mounted) return;
    final next = List<HamyarTask>.of(_tasks!);
    if (index == null) {
      next.add(task);
    } else {
      next[index] = task;
    }
    await _save(next);
  }

  Future<void> _delete(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('این کار حذف شود؟'),
          content: Text(_tasks![index].title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await _save(List<HamyarTask>.of(_tasks!)..removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final today = hamyarDay(DateTime.now());
    final tasks = _tasks;
    final visible = tasks == null
        ? const <int>[]
        : hamyarTaskOrder(tasks, today, week: _week);
    final completed = visible.where((index) => tasks![index].done).length;
    final remaining = visible.fold<int>(0, (total, index) {
      final task = tasks![index];
      return total + (task.done ? 0 : task.minutes);
    });

    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        key: const PageStorageKey('hamyar-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('همیار تحصیلی',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 6),
                  const Text('برنامهٔ درس‌ها و تمرین‌ها؛ فقط روی همین دستگاه'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.storageKey == null)
            const Card(
              child: ListTile(
                title: Text('حساب این نشست شناسایی نشد.'),
                subtitle: Text('برای باز کردن برنامهٔ شخصی، دوباره وارد شو.'),
              ),
            )
          else if (_loadFailed)
            Card(
              child: ListTile(
                title: const Text('خواندن برنامه ممکن نشد.'),
                trailing: TextButton(
                  onPressed: () {
                    setState(() => _loadFailed = false);
                    _load();
                  },
                  child: const Text('تلاش دوباره'),
                ),
              ),
            )
          else if (tasks == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: const Text('امروز'),
                  selected: !_week,
                  onSelected: (_) => setState(() => _week = false),
                ),
                ChoiceChip(
                  label: const Text('۷ روز آینده'),
                  selected: _week,
                  onSelected: (_) => setState(() => _week = true),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                title: Text(_week
                    ? '${_dateLabel(today)} تا ${_dateLabel(hamyarDay(today, 6))}'
                    : _dateLabel(today)),
                subtitle: Text(
                  '${_fa(completed)} از ${_fa(visible.length)} انجام شده'
                  ' · ${_fa(remaining)} دقیقه باقی مانده',
                ),
              ),
            ),
            if (_saving) const LinearProgressIndicator(),
            if (visible.isEmpty)
              Card(
                child: ListTile(
                  title: Text(_week
                      ? 'برای این بازه کاری ثبت نشده است.'
                      : 'برای امروز کاری ثبت نشده است.'),
                ),
              ),
            for (final index in visible)
              Card(
                child: ListTile(
                  leading: Checkbox(
                    value: tasks[index].done,
                    onChanged: _saving
                        ? null
                        : (done) => _save(List<HamyarTask>.of(tasks)
                          ..[index] = tasks[index].withDone(done ?? false)),
                  ),
                  title: Text(tasks[index].title),
                  subtitle: Text(_taskDetails(tasks[index], today)),
                  trailing: PopupMenuButton<String>(
                    enabled: !_saving,
                    tooltip: 'گزینه‌های کار',
                    onSelected: (action) {
                      if (action == 'edit') {
                        _edit(today, index);
                      } else {
                        _delete(index);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('ویرایش و جابه‌جایی')),
                      PopupMenuItem(value: 'delete', child: Text('حذف')),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _saving ? null : () => _edit(today),
              icon: const Icon(Icons.add_rounded),
              label: const Text('افزودن کار درسی'),
            ),
          ],
        ],
      ),
    );
  }

  String _taskDetails(HamyarTask task, DateTime today) => [
        _dateLabel(task.day),
        '${_fa(task.minutes)} دقیقه',
        if (task.important) 'مهم',
        if (!task.done && task.day.isBefore(today)) 'عقب‌افتاده',
      ].join(' · ');
}

class _TaskDialog extends StatefulWidget {
  const _TaskDialog({required this.today, this.initial});

  final DateTime today;
  final HamyarTask? initial;

  @override
  State<_TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<_TaskDialog> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _minutes = TextEditingController(
    text: _fa(widget.initial?.minutes ?? 20),
  );
  late DateTime _day = widget.initial?.day ?? widget.today;
  late bool _important = widget.initial?.important ?? false;

  @override
  void dispose() {
    _title.dispose();
    _minutes.dispose();
    super.dispose();
  }

  int? _parseMinutes(String? value) {
    var input = (value ?? '').trim();
    for (var i = 0; i < 10; i++) {
      input = input.replaceAll('۰۱۲۳۴۵۶۷۸۹'[i], '$i');
      input = input.replaceAll('٠١٢٣٤٥٦٧٨٩'[i], '$i');
    }
    return RegExp(r'^[0-9]+$').hasMatch(input) ? int.tryParse(input) : null;
  }

  @override
  Widget build(BuildContext context) {
    final days = <DateTime>{
      for (var i = 0; i < 7; i++) hamyarDay(widget.today, i),
      if (widget.initial != null) widget.initial!.day,
    }.toList()..sort();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Text(widget.initial == null ? 'کار درسی جدید' : 'ویرایش کار درسی'),
        scrollable: true,
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _title,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'نام درس یا تمرین'),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'نام درس یا تمرین را بنویس.'
                    : null,
              ),
              TextFormField(
                controller: _minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'مدت (دقیقه)'),
                validator: (value) {
                  final minutes = _parseMinutes(value);
                  return minutes == null || minutes < 1 || minutes > 480
                      ? 'مدت را از ۱ تا ۴۸۰ دقیقه وارد کن.'
                      : null;
                },
              ),
              DropdownButtonFormField<DateTime>(
                value: _day,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'روز انجام'),
                items: [
                  for (final day in days)
                    DropdownMenuItem(
                      value: day,
                      child: Text(day == widget.today
                          ? 'امروز · ${_dateLabel(day)}'
                          : _dateLabel(day)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _day = value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('اولویت بالا'),
                value: _important,
                onChanged: (value) => setState(() => _important = value),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.pop(
                context,
                HamyarTask(
                  title: _title.text.trim(),
                  day: _day,
                  minutes: _parseMinutes(_minutes.text)!,
                  important: _important,
                  done: widget.initial?.done ?? false,
                ),
              );
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
  }
}
