import 'package:flutter/material.dart';

import 'hamyar_lessons.dart';
import 'hamyar_plan.dart';

/// Returns the topic only when the learner asks to schedule a review.
class HamyarLearningPage extends StatefulWidget {
  const HamyarLearningPage(
      {super.key, required this.practice, required this.canPlan});

  final bool practice;
  final bool canPlan;

  @override
  State<HamyarLearningPage> createState() => _HamyarLearningPageState();
}

class _HamyarLearningPageState extends State<HamyarLearningPage> {
  HamyarTopic? _topic;
  late bool _practice = widget.practice;
  int _index = 0;
  int _misses = 0;
  int _firstTry = 0;
  int? _selected;
  bool _reveal = false;
  bool _hint = false;
  bool _finished = false;

  void _resetQuestion() {
    _selected = null;
    _misses = 0;
    _reveal = false;
    _hint = false;
  }

  void _open(HamyarTopic? topic, bool practice) => setState(() {
        _topic = topic;
        _practice = practice;
        _index = 0;
        _firstTry = 0;
        _finished = false;
        _resetQuestion();
      });

  @override
  Widget build(BuildContext context) {
    final topic = _topic;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
            title:
                Text(_practice ? 'از من سؤال بپرس' : 'این مبحث را نمی‌فهمم')),
        body: ListView(
          key: ValueKey((topic, _practice, _index, _finished)),
          padding: const EdgeInsets.all(16),
          children: [
            if (topic == null) ...[
              Text('ریاضی پنجم دبستان',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text(
                  'یک مبحث را انتخاب کن. توضیح‌ها و سؤال‌های این بخش آماده‌اند و بدون اینترنت کار می‌کنند.'),
              const SizedBox(height: 12),
              for (final item in hamyarTopics)
                Card(
                  child: ListTile(
                    title: Text(item.title),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => _open(item, _practice),
                  ),
                ),
            ] else ...[
              Text(topic.title,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              if (!_practice) ...[
                Text(topic.summary),
                const SizedBox(height: 12),
                for (var i = 0; i < topic.examples.length; i++)
                  _note('مثال ${hamyarFa(i + 1)}', topic.examples[i]),
                const SizedBox(height: 8),
                FilledButton(
                    onPressed: () => _open(topic, true),
                    child: const Text('حالا یک تمرین حل کنیم')),
              ] else if (_finished) ...[
                _note('تمرین تمام شد',
                    'در تلاش اول، ${hamyarFa(_firstTry)} از ${hamyarFa(topic.questions.length)} سؤال را درست جواب دادی.'),
                if (widget.canPlan)
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context, topic.title),
                    icon: const Icon(Icons.event_available_outlined),
                    label: const Text('پیشنهاد مرور برای فردا'),
                  ),
                OutlinedButton(
                    onPressed: () => _open(topic, true),
                    child: const Text('تکرار تمرین')),
              ] else
                ..._question(topic),
              if (_practice)
                TextButton(
                    onPressed: () => _open(topic, false),
                    child: const Text('توضیح و مثال‌های همین مبحث')),
              TextButton(
                  onPressed: () => _open(null, widget.practice),
                  child: const Text('انتخاب مبحث دیگر')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _note(String title, String body) => Card(
        child: ListTile(title: Text(title), subtitle: Text(body)),
      );

  List<Widget> _question(HamyarTopic topic) {
    final question = topic.questions[_index];
    final selected = _selected;
    final correct = selected == question.answer;
    return [
      Text(
          'سؤال ${hamyarFa(_index + 1)} از ${hamyarFa(topic.questions.length)}'),
      const SizedBox(height: 8),
      Text(question.prompt, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      for (var i = 0; i < question.options.length; i++)
        Card(
          child: ListTile(
            selected: selected == i,
            leading: Icon(selected == i
                ? Icons.radio_button_checked
                : Icons.radio_button_off),
            title: Text(question.options[i]),
            enabled: !_reveal,
            onTap: _reveal
                ? null
                : () {
                    if (selected == i) return;
                    setState(() {
                      _selected = i;
                      if (i == question.answer) {
                        if (_misses == 0 && !_hint) _firstTry++;
                        _reveal = true;
                      } else {
                        _misses++;
                        _hint = true;
                        _reveal = _misses >= 2;
                      }
                    });
                  },
          ),
        ),
      if (selected != null && !correct)
        _note(
            _reveal
                ? 'چرا این گزینه درست نیست؟'
                : 'این گزینه درست نیست؛ دوباره امتحان کن',
            question.feedback[selected]),
      if (_hint && !_reveal) _note('راهنمایی', question.hint),
      if (!_hint && !_reveal)
        TextButton(
            onPressed: () => setState(() => _hint = true),
            child: const Text('یک راهنمایی بده')),
      if (_reveal) ...[
        _note(correct ? 'آفرین، درست است' : 'پاسخ و روش حل', question.solution),
        FilledButton(
          onPressed: () => setState(() {
            if (_index + 1 == topic.questions.length) {
              _finished = true;
            } else {
              _index++;
              _resetQuestion();
            }
          }),
          child: Text(_index + 1 == topic.questions.length
              ? 'دیدن نتیجه'
              : 'سؤال بعدی'),
        ),
      ],
    ];
  }
}
