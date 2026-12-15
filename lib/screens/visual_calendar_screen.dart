import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../core/fa_format.dart';
import '../services/api_client.dart';
import '../widgets/shell_router.dart';

class VisualCalendarScreen extends StatefulWidget {
  const VisualCalendarScreen({super.key});

  @override
  State<VisualCalendarScreen> createState() => _VisualCalendarScreenState();
}

class _VisualCalendarScreenState extends State<VisualCalendarScreen> {
  Jalali _focusedJalali = Jalali.now();
  Jalali? _selectedJalali;
  bool _loading = true;
  String? _error;

  late final Map<String, List<Map<String, dynamic>>> _events = {
    _dateKey(Jalali.fromDateTime(DateTime(2026, 11, 5))): [
      {'title': 'امتحان ریاضی', 'type': 'exam', 'color': Colors.red},
    ],
    _dateKey(Jalali.fromDateTime(DateTime(2026, 11, 8))): [
      {'title': 'تحویل پروژه فیزیک', 'type': 'assignment', 'color': Colors.blue},
    ],
    _dateKey(Jalali.fromDateTime(DateTime(2026, 11, 12))): [
      {'title': 'مسابقات ورزشی درون‌مدرسه‌ای', 'type': 'cultural', 'color': Colors.green},
    ],
    _dateKey(Jalali.fromDateTime(DateTime(2026, 11, 15))): [
      {'title': 'تعطیل رسمی', 'type': 'holiday', 'color': Colors.amber},
    ],
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _error == null) {
      _loadEvents();
    }
  }

  String _dateKey(Jalali j) {
    return '${j.year}-${j.month.toString().padLeft(2, '0')}-${j.day.toString().padLeft(2, '0')}';
  }

  Color _eventColor(String type) {
    final normalized = type.toLowerCase();
    if (normalized.contains('exam') || normalized.contains('test') || normalized.contains('امتحان')) return Colors.red;
    if (normalized.contains('assign') || normalized.contains('homework') || normalized.contains('تکلیف')) return Colors.blue;
    if (normalized.contains('holiday') || normalized.contains('تعطیل')) return Colors.amber;
    return Colors.green;
  }

  String _eventTitleFa(String type) {
    final normalized = type.toLowerCase();
    if (normalized.contains('exam') || normalized.contains('test')) return 'امتحان';
    if (normalized.contains('assign') || normalized.contains('homework')) return 'تکلیف';
    if (normalized.contains('holiday')) return 'تعطیل رسمی';
    return 'فرهنگی و ورزشی';
  }

  List<dynamic> _asList(dynamic response) {
    if (response is List) return response;
    if (response is Map) {
      for (final key in ['results', 'events', 'data', 'items']) {
        final value = response[key];
        if (value is List) return value;
        if (value is Map) {
          final nested = _asList(value);
          if (nested.isNotEmpty) return nested;
        }
      }
    }
    return const [];
  }

  Future<void> _loadEvents() async {
    dynamic response;
    Object? firstError;
    for (final path in [
      '/api/v1/calendar-events/unified-timeline/',
      '/api/v1/calendar-events/',
    ]) {
      try {
        response = await ApiClient.get(path, auth: false);
        break;
      } catch (error) {
        firstError ??= error;
      }
    }

    final rows = _asList(response);
    for (final raw in rows) {
      if (raw is! Map) continue;
      final dateStr = raw['date'] ?? raw['start_date'] ?? raw['start'] ?? raw['event_date'];
      if (dateStr == null) continue;

      Jalali? jDate;
      final rawStr = dateStr.toString().trim();
      final dateOnly = rawStr.length >= 10 ? rawStr.substring(0, 10) : rawStr;
      final parts = dateOnly.split('-');
      if (parts.length == 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          if (y > 1300 && y < 1500) {
            jDate = Jalali(y, m, d);
          } else {
            jDate = Jalali.fromDateTime(DateTime(y, m, d));
          }
        }
      }
      if (jDate == null) continue;

      final title = (raw['title'] ?? raw['name'] ?? raw['summary'] ?? 'رویداد آموزشی').toString();
      final type = (raw['type'] ?? raw['category'] ?? raw['event_type'] ?? 'cultural').toString();
      final key = _dateKey(jDate);

      final dayEvents = _events.putIfAbsent(key, () => []);
      if (dayEvents.any((event) => event['title'] == title && event['type'] == type)) continue;
      dayEvents.add({'title': title, 'type': type, 'color': _eventColor(type)});
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = rows.isEmpty && firstError != null
          ? 'دریافت رویدادها ممکن نشد؛ رویدادهای نمونه نمایش داده می‌شوند.'
          : null;
    });
  }

  List<Map<String, dynamic>> _getEventsForJalali(Jalali j) =>
      _events[_dateKey(j)] ?? const [];

  String _jalaliMonthName(int month) {
    const months = [
      '', 'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
      'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'
    ];
    return (month >= 1 && month <= 12) ? months[month] : '';
  }

  @override
  Widget build(BuildContext context) {
    final activeJalali = _selectedJalali ?? _focusedJalali;
    final events = _getEventsForJalali(activeJalali);

    final firstDayOfMonth = Jalali(_focusedJalali.year, _focusedJalali.month, 1);
    final startWeekDay = (firstDayOfMonth.toDateTime().weekday + 1) % 7;
    final daysInMonth = firstDayOfMonth.monthLength;
    final totalCells = ((startWeekDay + daysInMonth + 6) ~/ 7) * 7;

    return Scaffold(
      appBar: ShellRouter.insideShell(context) ? null : AppBar(
        title: const Text('تقویم آموزشی'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [IconButton(onPressed: _loadEvents, tooltip: 'تازه‌سازی', icon: const Icon(Icons.refresh))],
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            MaterialBanner(
              content: Text(_error!),
              leading: const Icon(Icons.cloud_off),
              actions: [TextButton(onPressed: _loadEvents, child: const Text('تلاش دوباره'))],
            ),
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => setState(() {
                        _focusedJalali = _focusedJalali.addMonths(-1);
                        _selectedJalali = null;
                      }),
                    ),
                    Text(
                      faDigits('${_jalaliMonthName(_focusedJalali.month)} ${_focusedJalali.year}'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setState(() {
                        _focusedJalali = _focusedJalali.addMonths(1);
                        _selectedJalali = null;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج']
                      .map((d) => Text(d, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)))
                      .toList(),
                ),
                const Divider(),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisExtent: 44,
                  ),
                  itemCount: totalCells,
                  itemBuilder: (context, index) {
                    final dayNumber = index - startWeekDay + 1;
                    if (dayNumber < 1 || dayNumber > daysInMonth) {
                      return const SizedBox.shrink();
                    }

                    final currentJalali = Jalali(_focusedJalali.year, _focusedJalali.month, dayNumber);
                    final nowJalali = Jalali.now();
                    final isToday = currentJalali.year == nowJalali.year &&
                        currentJalali.month == nowJalali.month &&
                        currentJalali.day == nowJalali.day;

                    final isSelected = _selectedJalali != null &&
                        _selectedJalali!.year == currentJalali.year &&
                        _selectedJalali!.month == currentJalali.month &&
                        _selectedJalali!.day == currentJalali.day;

                    final dayEvents = _getEventsForJalali(currentJalali);

                    return GestureDetector(
                      onTap: () => setState(() {
                        _selectedJalali = currentJalali;
                      }),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.indigo
                              : (isToday ? Colors.orange.shade100 : Colors.grey.shade100),
                          shape: BoxShape.circle,
                          border: isToday && !isSelected
                              ? Border.all(color: Colors.orange, width: 1.5)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              faDigits(dayNumber),
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (dayEvents.isNotEmpty)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: dayEvents.take(3).map((e) => Container(
                                  width: 4,
                                  height: 4,
                                  margin: const EdgeInsets.symmetric(horizontal: 0.5),
                                  decoration: BoxDecoration(shape: BoxShape.circle, color: e['color'] as Color),
                                )).toList(),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceAround,
              spacing: 10,
              runSpacing: 6,
              children: [
                _buildLegendItem('امتحان', Colors.red),
                _buildLegendItem('تکلیف', Colors.blue),
                _buildLegendItem('فرهنگی و ورزشی', Colors.green),
                _buildLegendItem('تعطیل', Colors.amber),
              ],
            ),
          ),
          const Divider(height: 16),
          Expanded(
            child: events.isEmpty
                ? const Center(child: Text('برای این روز رویدادی ثبت نشده است.'))
                : ListView.builder(
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final ev = events[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(backgroundColor: ev['color'] as Color, radius: 6),
                          title: Text(ev['title'].toString()),
                          subtitle: Text('نوع رویداد: ${_eventTitleFa(ev['type'].toString())}'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      );
}
