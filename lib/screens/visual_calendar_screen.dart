import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../services/api_client.dart';
import '../widgets/shell_router.dart';

class VisualCalendarScreen extends StatefulWidget {
  const VisualCalendarScreen({super.key});

  @override
  State<VisualCalendarScreen> createState() => _VisualCalendarScreenState();
}

class _VisualCalendarScreenState extends State<VisualCalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  bool _loading = true;
  String? _error;

  // Sample events remain available offline and are combined with live events.
  final Map<DateTime, List<Map<String, dynamic>>> _events = {
    DateTime(2026, 11, 5): [
      {'title': 'امتحان ریاضی', 'type': 'exam', 'color': Colors.red},
    ],
    DateTime(2026, 11, 8): [
      {'title': 'تحویل پروژه فیزیک', 'type': 'assignment', 'color': Colors.blue},
    ],
    DateTime(2026, 11, 12): [
      {'title': 'مسابقات ورزشی درون‌مدرسه‌ای', 'type': 'cultural', 'color': Colors.green},
    ],
    DateTime(2026, 11, 15): [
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

  DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return DateTime(value.year, value.month, value.day);
    if (value == null) return null;
    final parsed = DateTime.tryParse(value.toString());
    return parsed == null ? null : DateTime(parsed.year, parsed.month, parsed.day);
  }

  Color _eventColor(String type) {
    final normalized = type.toLowerCase();
    if (normalized.contains('exam') || normalized.contains('test') || normalized.contains('امتحان')) return Colors.red;
    if (normalized.contains('assign') || normalized.contains('homework') || normalized.contains('تکلیف')) return Colors.blue;
    if (normalized.contains('holiday') || normalized.contains(' تعطیل') || normalized.contains('تعطیل')) return Colors.amber;
    return Colors.green;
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
        response = await ApiClient.instance.get(path, auth: false);
        break;
      } catch (error) {
        firstError ??= error;
      }
    }

    final rows = _asList(response);
    var added = 0;
    for (final raw in rows) {
      if (raw is! Map) continue;
      final date = _parseDate(raw['date'] ?? raw['start_date'] ?? raw['start'] ?? raw['event_date']);
      if (date == null) continue;
      final title = (raw['title'] ?? raw['name'] ?? raw['summary'] ?? 'رویداد آموزشی').toString();
      final type = (raw['type'] ?? raw['category'] ?? raw['event_type'] ?? 'cultural').toString();
      final dayKey = DateTime(date.year, date.month, date.day);
      final dayEvents = _events.putIfAbsent(dayKey, () => []);
      if (dayEvents.any((event) => event['title'] == title && event['type'] == type)) continue;
      dayEvents.add({'title': title, 'type': type, 'color': _eventColor(type)});
      added++;
    }

    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = rows.isEmpty && firstError != null
          ? 'دریافت رویدادها ممکن نشد؛ رویدادهای نمونه نمایش داده می‌شوند.'
          : null;
    });
  }

  List<Map<String, dynamic>> _getEventsForDay(DateTime day) =>
      _events[DateTime(day.year, day.month, day.day)] ?? const [];

  @override
  Widget build(BuildContext context) {
    final events = _getEventsForDay(_selectedDay ?? _focusedDay);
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
          TableCalendar<Map<String, dynamic>>(
            firstDay: DateTime.utc(2024, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) => setState(() {
              _selectedDay = DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
              _focusedDay = focusedDay;
            }),
            eventLoader: _getEventsForDay,
            calendarStyle: const CalendarStyle(
              todayDecoration: BoxDecoration(color: Colors.orangeAccent, shape: BoxShape.circle),
              selectedDecoration: BoxDecoration(color: Colors.indigo, shape: BoxShape.circle),
              markerDecoration: BoxDecoration(color: Colors.purple, shape: BoxShape.circle),
            ),
            calendarBuilders: CalendarBuilders<Map<String, dynamic>>(
              markerBuilder: (context, date, dayEvents) {
                if (dayEvents.isEmpty) return null;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: dayEvents.take(5).map((event) => Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: event['color'] as Color),
                  )).toList(),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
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
          const Divider(height: 24),
          Expanded(
            child: events.isEmpty
                ? const Center(child: Text('برای این روز رویدادی ثبت نشده است.'))
                : ListView.builder(
                    itemCount: events.length,
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(backgroundColor: event['color'] as Color, radius: 6),
                          title: Text(event['title'] as String),
                          subtitle: Text('نوع رویداد: ${event['type']}'),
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
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      );
}
