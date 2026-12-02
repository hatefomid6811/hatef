import '../messages/live_event_dialog.dart';
// Archive release: HatefNDB2260 (based on HatefNDB2259).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../services/api_client.dart';
import 'attendance_reports_dialog.dart';
import 'class_attendance_filter_dialog.dart';
import 'class_attendance_report_dialog.dart';
import '../../widgets/out_of_school_activity_report_dialog.dart';

/// Gregorian date rendered in Persian calendar notation.
class _JalaliDate {
  final int year;
  final int month;
  final int day;
  const _JalaliDate(this.year, this.month, this.day);

  static const _monthNames = <String>[
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  static _JalaliDate fromDateTime(DateTime date) {
    var gy = date.year - 1600;
    final gm = date.month - 1;
    final gd = date.day - 1;
    const gMonthDays = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    var gDayNo = 365 * gy + ((gy + 3) ~/ 4) - ((gy + 99) ~/ 100) + ((gy + 399) ~/ 400);
    for (var i = 0; i < gm; i++) gDayNo += gMonthDays[i];
    if (gm > 1 && ((gy % 4 == 0 && gy % 100 != 0) || gy % 400 == 0)) gDayNo++;
    gDayNo += gd;
    var jDayNo = gDayNo - 79;
    final jNp = jDayNo ~/ 12053;
    jDayNo %= 12053;
    var jy = 979 + 33 * jNp + 4 * (jDayNo ~/ 1461);
    jDayNo %= 1461;
    if (jDayNo >= 366) {
      jy += (jDayNo - 1) ~/ 365;
      jDayNo = (jDayNo - 1) % 365;
    }
    const jMonthDays = [31, 31, 31, 31, 31, 31, 30, 30, 30, 30, 30, 29];
    var jm = 0;
    while (jm < 11 && jDayNo >= jMonthDays[jm]) {
      jDayNo -= jMonthDays[jm++];
    }
    return _JalaliDate(jy, jm + 1, jDayNo + 1);
  }

  String formatFull() => '$day ${_monthNames[month - 1]} $year';
}

List<dynamic> _results(dynamic response) {
  if (response is List) return response;
  if (response is Map && response['results'] is List) return response['results'] as List;
  return <dynamic>[];
}

String _datePart(dynamic value) => value?.toString().split('T').first.split(' ').first ?? '';
String _timePart(dynamic value) {
  final text = value?.toString() ?? '';
  if (text.contains('T')) return text.split('T').last.split('.').first;
  if (text.contains(' ')) return text.split(' ').last.split('.').first;
  return text;
}

class EducationScreen extends StatelessWidget {
  const EducationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('آموزش و ارزیابی'),
          actions: [
            IconButton(tooltip: 'ثبت گزارش زنده اردو / مسابقه', icon: const Icon(Icons.campaign), onPressed: () { LiveEventDialog.show(context); }),
            IconButton(
              tooltip: 'ثبت گزارش لحظه‌ای خارج از مدرسه',
              icon: const Icon(Icons.camera_alt_outlined),
              onPressed: () => showDialog(
                context: context,
                builder: (context) => const OutOfSchoolActivityReportDialog(roleTitle: 'دبیر'),
              ),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'تکالیف', icon: Icon(Icons.assignment_outlined)),
              Tab(text: 'گزارشات درسی', icon: Icon(Icons.assessment_outlined)),
              Tab(text: 'تقویم بصری', icon: Icon(Icons.calendar_month_outlined)),
              Tab(text: 'حضور و غیاب', icon: Icon(Icons.fact_check_outlined)),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_AssignmentsTab(), _GradesTab(), _CalendarTab(), _AttendanceTab()],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView(this.message, this.onRetry);

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('تلاش مجدد')),
          ]),
        ),
      );
}

class _AssignmentsTab extends StatefulWidget {
  const _AssignmentsTab();
  @override
  State<_AssignmentsTab> createState() => _AssignmentsTabState();
}

class _AssignmentsTabState extends State<_AssignmentsTab> {
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final response = await ApiClient.instance.get('/api/v1/education/assignments/');
      if (mounted) setState(() { _items = _results(response); _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = 'خطا در بارگذاری تکالیف: $e'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorView(_error!, _load);
    if (_items.isEmpty) return const Center(child: Text('تکلیفی ثبت نشده است.'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (context, index) {
          final raw = _items[index];
          if (raw is! Map) return const SizedBox.shrink();
          final item = Map<String, dynamic>.from(raw);
          final due = item['due_at'];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.assignment)),
              title: Text(item['title']?.toString() ?? 'بدون عنوان'),
              subtitle: Text('درس: ${item['course'] ?? 'نامشخص'}\nمهلت: ${due ?? 'تعیین نشده'}'),
              isThreeLine: true,
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => _AssignmentDetailSheet(item: item, onSubmitted: _load),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AssignmentDetailSheet extends StatefulWidget {
  final Map<String, dynamic> item;
  final Future<void> Function() onSubmitted;
  const _AssignmentDetailSheet({required this.item, required this.onSubmitted});
  @override
  State<_AssignmentDetailSheet> createState() => _AssignmentDetailSheetState();
}

class _AssignmentDetailSheetState extends State<_AssignmentDetailSheet> {
  final _noteController = TextEditingController();
  File? _file;
  bool _submitting = false;

  @override
  void dispose() { _noteController.dispose(); super.dispose(); }

  Future<void> _pickFile() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) setState(() => _file = File(picked.path));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطا در انتخاب فایل: $e')));
    }
  }

  Future<void> _submit() async {
    if (_file == null && _noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فایل یا توضیحات پاسخ را وارد کنید.')));
      return;
    }
    final id = widget.item['id'];
    if (id == null) return;
    setState(() => _submitting = true);
    try {
      await ApiClient.instance.uploadMultipart(
        '/api/v1/education/assignments/$id/submit/',
        fields: {'note': _noteController.text.trim()},
        files: _file == null ? null : {'file': _file!.path},
      );
      if (!mounted) return;
      Navigator.pop(context);
      await widget.onSubmitted();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('پاسخ تکلیف با موفقیت ارسال شد.'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطا در ارسال پاسخ: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
          child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(widget.item['title']?.toString() ?? 'بدون عنوان', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Text(widget.item['description']?.toString() ?? 'توضیحاتی وجود ندارد.'),
            const Divider(height: 28),
            Text('درس: ${widget.item['course'] ?? 'نامشخص'}'),
            Text('مهلت ارسال: ${widget.item['due_at'] ?? 'تعیین نشده'}'),
            const SizedBox(height: 14),
            TextField(controller: _noteController, maxLines: 3, decoration: const InputDecoration(labelText: 'توضیحات پاسخ (اختیاری)', border: OutlineInputBorder())),
            const SizedBox(height: 14),
            Row(children: [
              ElevatedButton.icon(onPressed: _submitting ? null : _pickFile, icon: const Icon(Icons.attach_file), label: const Text('انتخاب فایل')),
              const SizedBox(width: 10),
              Expanded(child: Text(_file?.path.split('/').last ?? 'فایلی انتخاب نشده است', overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 18),
            ElevatedButton(onPressed: _submitting ? null : _submit, child: _submitting ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator()) : const Text('ارسال پاسخ تکلیف')),
          ]),),
        ),
      );
}

class _GradesTab extends StatefulWidget {
  const _GradesTab();
  @override
  State<_GradesTab> createState() => _GradesTabState();
}

class _GradesTabState extends State<_GradesTab> {
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try { final response = await ApiClient.instance.get('/api/v1/education/grades/'); if (mounted) setState(() { _items = _results(response); _loading = false; }); }
    catch (e) { if (mounted) setState(() { _loading = false; _error = 'خطا در دریافت نمرات: $e'; }); }
  }
  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorView(_error!, _load);
    if (_items.isEmpty) return const Center(child: Text('نمره‌ای ثبت نشده است.'));
    return RefreshIndicator(onRefresh: _load, child: ListView.builder(itemCount: _items.length, itemBuilder: (_, i) {
      final item = Map<String, dynamic>.from(_items[i] as Map);
      return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: ListTile(
        title: Text(item['course']?.toString() ?? 'درس نامشخص', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('تاریخ ثبت: ${item['created_at'] ?? '-'}'),
        trailing: Text(item['score']?.toString() ?? '-', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
      ));
    }));
  }
}

class _CalendarTab extends StatefulWidget {
  const _CalendarTab();

  @override
  State<_CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<_CalendarTab> {
  bool _loading = true;
  Map<DateTime, List<dynamic>> _eventsMap = {};
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime(_focusedDay.year, _focusedDay.month, _focusedDay.day);
    _loadCalendarEvents();
  }

  Future<void> _loadCalendarEvents() async {
    setState(() { _loading = true; _error = null; });
    dynamic responseData;
    try {
      responseData = await ApiClient.instance.get('/api/v1/calendar-events/unified-timeline/');
    } catch (_) {
      try {
        responseData = await ApiClient.instance.get('/api/v1/calendar-events/');
      } catch (e) {
        if (!mounted) return;
        setState(() { _error = 'خطا در بارگذاری تقویم: $e'; _loading = false; });
        return;
      }
    }
    if (!mounted) return;
    List rawList = [];
    if (responseData is List) {
      rawList = responseData;
    } else if (responseData is Map) {
      rawList = responseData['results'] ?? responseData['events'] ?? responseData['data'] ?? [];
    }
    final eventsTemp = <DateTime, List<dynamic>>{};
    for (final item in rawList) {
      if (item is! Map) continue;
      final dateStr = item['starts_at'] ?? item['start_date'] ?? item['date'];
      if (dateStr == null) continue;
      final dt = DateTime.tryParse(dateStr.toString());
      if (dt != null) {
        final dateKey = DateTime(dt.year, dt.month, dt.day);
        eventsTemp.putIfAbsent(dateKey, () => []).add(item);
      }
    }
    setState(() { _eventsMap = eventsTemp; _loading = false; });
  }

  List<dynamic> _getEventsForDay(DateTime day) => _eventsMap[DateTime(day.year, day.month, day.day)] ?? [];

  Color _getEventColor(String? eventType) {
    switch (eventType?.toLowerCase()) {
      case 'exam': return Colors.red;
      case 'assignment': return Colors.orange;
      case 'online_class': return Colors.blue;
      case 'cultural': return Colors.purple;
      case 'holiday': return Colors.green;
      default: return Colors.indigo;
    }
  }

  String _getEventTypeText(String? eventType) {
    switch (eventType?.toLowerCase()) {
      case 'exam': return 'آزمون';
      case 'assignment': return 'تکلیف';
      case 'online_class': return 'کلاس آنلاین';
      case 'cultural': return 'فرهنگی';
      case 'holiday': return 'تعطیل';
      default: return 'سایر رویدادها';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorView(_error!, _loadCalendarEvents);
    final selectedEvents = _selectedDay != null ? _getEventsForDay(_selectedDay!) : <dynamic>[];
    final jalali = _selectedDay != null ? _JalaliDate.fromDateTime(_selectedDay!) : null;
    return RefreshIndicator(
      onRefresh: _loadCalendarEvents,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))]),
          child: TableCalendar<dynamic>(
            firstDay: DateTime.utc(2024, 1, 1), lastDay: DateTime.utc(2035, 12, 31), focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day), calendarFormat: CalendarFormat.month,
            eventLoader: _getEventsForDay, startingDayOfWeek: StartingDayOfWeek.saturday,
            headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true, titleTextStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            calendarStyle: CalendarStyle(todayDecoration: BoxDecoration(color: Colors.indigo.withOpacity(0.3), shape: BoxShape.circle), selectedDecoration: const BoxDecoration(color: Colors.indigo, shape: BoxShape.circle), markerDecoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle)),
            onDaySelected: (selectedDay, focusedDay) { setState(() { _selectedDay = selectedDay; _focusedDay = focusedDay; }); },
            onPageChanged: (focusedDay) { _focusedDay = focusedDay; },
            calendarBuilders: CalendarBuilders<dynamic>(markerBuilder: (context, date, events) {
              if (events.isEmpty) return null;
              return Positioned(bottom: 4, child: Row(mainAxisSize: MainAxisSize.min, children: events.take(3).map((event) {
                final type = event is Map ? event['event_type'] : null;
                return Container(margin: const EdgeInsets.symmetric(horizontal: 1), width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: _getEventColor(type?.toString())));
              }).toList()));
            }),
          ),
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _buildLegendItem('آزمون', Colors.red), _buildLegendItem('تکلیف', Colors.orange), _buildLegendItem('کلاس آنلاین', Colors.blue), _buildLegendItem('فرهنگی', Colors.purple), _buildLegendItem('سایر', Colors.indigo),
        ])),
        const SizedBox(height: 16),
        Text(jalali != null ? 'رویدادهای روز ${jalali.formatFull()}' : 'رویدادهای روز', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        selectedEvents.isEmpty
            ? Container(padding: const EdgeInsets.all(24), alignment: Alignment.center, child: const Text('هیچ رویدادی برای این روز ثبت نشده است.', style: TextStyle(color: Colors.grey)))
            : ListView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: selectedEvents.length, itemBuilder: (context, index) {
                final item = selectedEvents[index];
                final title = item['title']?.toString() ?? 'رویداد';
                final type = item['event_type']?.toString();
                final metadata = item['metadata'];
                final desc = item['description']?.toString() ?? (metadata is Map ? metadata['description']?.toString() ?? '' : '');
                final color = _getEventColor(type);
                return Card(margin: const EdgeInsets.symmetric(vertical: 4), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), child: ListTile(
                  leading: CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(Icons.event, color: color)),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: desc.isNotEmpty ? Text(desc) : null,
                  trailing: Chip(backgroundColor: color.withOpacity(0.1), label: Text(_getEventTypeText(type), style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold))),
                ));
              }),
      ]),
    );
  }

  Widget _buildLegendItem(String label, Color color) => Container(
    margin: const EdgeInsets.only(left: 8), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: color)), const SizedBox(width: 6), Text(label, style: const TextStyle(fontSize: 11, color: Colors.black87))]),
  );
}

class _AttendanceTab extends StatefulWidget {
  const _AttendanceTab();
  @override
  State<_AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<_AttendanceTab> {
  DateTime _selected = DateTime.now();
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try { final response = await ApiClient.instance.get('/api/v1/education/attendance/'); if (mounted) setState(() { _items = _results(response); _loading = false; }); }
    catch (e) { if (mounted) setState(() { _loading = false; _error = 'خطا در دریافت حضور و غیاب: $e'; }); }
  }
  Future<void> _chooseDate() async {
    final picked = await showDatePicker(context: context, initialDate: _selected, firstDate: DateTime(2020), lastDate: DateTime(2035));
    if (picked != null) setState(() => _selected = picked);
  }
  Color _statusColor(String? value) => const {'present': Colors.green, 'absent': Colors.red, 'late': Colors.orange, 'excused': Colors.blue}[value] ?? Colors.grey;
  String _statusText(String? value) => const {'present': 'حاضر', 'absent': 'غایب', 'late': 'تأخیر', 'excused': 'موجه'}[value] ?? 'ثبت نشده';
  @override
  Widget build(BuildContext context) {
    final iso = '${_selected.year.toString().padLeft(4, '0')}-${_selected.month.toString().padLeft(2, '0')}-${_selected.day.toString().padLeft(2, '0')}';
    final records = _items.where((raw) => raw is Map && _datePart(raw['date']) == iso).toList();
    final jalali = _JalaliDate.fromDateTime(_selected);
    return Column(children: [
      Container(color: Colors.blue.shade50, padding: const EdgeInsets.all(14), child: Row(children: [
        Expanded(child: Text('تاریخ: ${jalali.formatFull()}', style: const TextStyle(fontWeight: FontWeight.bold))),
        ElevatedButton(onPressed: _chooseDate, child: const Text('تغییر تاریخ')),
      ])),
      AttendanceReportsEntry(
        onReportSelected: (request) {
          switch (request.type) {
            case AttendanceReportType.fullClassAttendance:
              showClassAttendanceFilterDialog(
                context: context,
                selectedDate: request.date,
                reportType: request.type,
                onSubmitted: (params) {
                  showClassAttendanceReportDialog(
                    context: context,
                    params: params,
                  );
                },
              );
              break;

            case AttendanceReportType.classAbsenteesOnly:
              // پارت ۳:
              // باز کردن پنجره انتخاب پایه و شعبه
              break;

            case AttendanceReportType.schoolAbsenteesByPeriod:
              // پارت ۴:
              // باز کردن گزارش تجمیعی کل مدرسه
              break;
          }
        },
      ),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null ? _ErrorView(_error!, _load) : records.isEmpty ? const Center(child: Text('رکوردی برای این روز ثبت نشده است.')) : ListView.builder(itemCount: records.length, itemBuilder: (_, i) {
        final record = Map<String, dynamic>.from(records[i] as Map);
        final status = record['status']?.toString();
        final color = _statusColor(status);
        return Card(margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: ListTile(
          leading: CircleAvatar(backgroundColor: color.withOpacity(.15), child: Icon(Icons.school, color: color)),
          title: Text('زنگ ${record['period']?.toString().isNotEmpty == true ? record['period'] : 'نامشخص'}'),
          subtitle: Text('تاریخ: ${record['date'] ?? iso}'),
          trailing: Text(_statusText(status), style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ));
      })),
    ]);
  }
}
