import '../messages/live_event_dialog.dart';
// Archive release: HatefNDB2260 (based on HatefNDB2259).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_client.dart';
import '../../core/fa_format.dart';
import 'attendance_reports_dialog.dart';
import 'class_attendance_filter_dialog.dart';
import 'class_attendance_report_dialog.dart';
import '../../widgets/out_of_school_activity_report_dialog.dart';
import '../../widgets/app_header.dart';
import '../../widgets/shell_router.dart';
import 'education_artwork_tabs.dart';
import 'education_book_dialog.dart';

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

  String formatFull() => '${faDigits(day)} ${_monthNames[month - 1]} ${faDigits(year)}';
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

class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key});

  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen>
    with SingleTickerProviderStateMixin {
  static const Color _navy = Color(0xFF17325C);
  static const Color _blue = Color(0xFF2E7BD6);
  static const Color _blueSoft = Color(0xFFDCEAFB);

  late final TabController _tabController =
      TabController(length: 4, vsync: this);

  bool _attendanceOpen = false;

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: ShellRouter.subpageAppBar(context, 'آموزش و ارزیابی'),
        body: Column(
          children: [
            _pageTitle(),
            EducationArtworkTabs(
              controller: _tabController,
              attendanceOpen: _attendanceOpen,
              onAttendanceTap: _openAttendanceReports,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                physics: const NeverScrollableScrollPhysics(),
                controller: _tabController,
                children: const [
                  _AssignmentsTab(),
                  _GradesTab(),
                  _CalendarTab(),
                  const SizedBox.shrink(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAttendanceReports() async {
    if (_attendanceOpen) return;
    setState(() => _attendanceOpen = true);
    try {
      await showAttendanceReportsDialog(
        context: context,
        onReportSelected: (request) {
          if (request.type == AttendanceReportType.fullClassAttendance) {
            showClassAttendanceFilterDialog(
              context: context,
              selectedDate: request.date,
              reportType: request.type,
              onSubmitted: (params) {
                showClassAttendanceReportDialog(context: context, params: params);
              },
            );
          }
        },
      );
    } finally {
      if (mounted) setState(() => _attendanceOpen = false);
    }
  }

  Widget _pageTitle() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: const Text(
        'آموزش و تکالیف',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _navy,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          height: 1.5,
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
  static const Color _navy = Color(0xFF17325C);

  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  static const List<Map<String, dynamic>> _placeholderItems = [
    {
      'title': 'تکلیف ریاضی هفتهٔ جاری',
      'course': 'ریاضی',
      'due_at': '۱۴۰۴ آبان ۱۰',
      'icon': Icons.menu_book_rounded,
      'accent': 0xFF2E7BD6,
      'soft': 0xFFDCEAFB,
      'isPlaceholder': true,
    },
    {
      'title': 'گزارش پیشرفت تحصیلی',
      'course': 'گزارش',
      'due_at': '۱۴۰۴ آبان ۸',
      'icon': Icons.workspace_premium_rounded,
      'accent': 0xFF9B51C9,
      'soft': 0xFFEEDFF8,
      'isPlaceholder': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ApiClient.get('/api/v1/education/assignments/');
      if (mounted) {
        setState(() {
          _items = _results(response);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _items = [];
          _error = 'خطا در بارگذاری تکالیف: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final bool usingPlaceholders = _items.isEmpty;
    final List<Map<String, dynamic>> rows = usingPlaceholders
        ? _placeholderItems
        : _items
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
        children: [
          if (_error != null) _errorBanner(),
          if (usingPlaceholders) _placeholderHint(),
          ...rows.map(_assignmentCard),
        ],
      ),
    );
  }

  Widget _errorBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE9A0A0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded,
              color: Color(0xFFC0392B), size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'دریافت تکالیف از سرور انجام نشد؛ موارد زیر نمونه هستند.',
              style: TextStyle(
                color: Color(0xFFC0392B),
                fontSize: 12,
                height: 1.7,
              ),
            ),
          ),
          TextButton(
            onPressed: _load,
            child: const Text('تلاش مجدد', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _placeholderHint() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 4),
      child: Text(
        'نمونهٔ پیش‌فرض — با ثبت اولین تکلیف توسط مدیر، به‌صورت خودکار حذف می‌شود.',
        style: TextStyle(
          color: _navy.withOpacity(0.6),
          fontSize: 11.5,
          height: 1.7,
        ),
      ),
    );
  }

  Widget _assignmentCard(Map<String, dynamic> item) {
    final bool isPlaceholder = item['isPlaceholder'] == true;
    final Color accent = Color(item['accent'] as int? ?? 0xFF2E7BD6);
    final Color soft = Color(item['soft'] as int? ?? 0xFFDCEAFB);
    final IconData icon =
        item['icon'] as IconData? ?? Icons.assignment_outlined;
    final String title = item['title']?.toString() ?? 'بدون عنوان';
    final String course = item['course']?.toString() ?? 'نامشخص';
    final String due = item['due_at']?.toString() ?? 'تعیین نشده';

    final borderColor = accent.withOpacity(0.26);
    final radius = BorderRadius.circular(20);
    final shape = RoundedRectangleBorder(borderRadius: radius);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.10),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  Color.lerp(Colors.white, soft, 0.60)!,
                  Color.lerp(Colors.white, soft, 0.23)!,
                ],
              ),
              borderRadius: radius,
              border: Border.all(color: borderColor, width: 1.2),
            ),
            child: InkWell(
              customBorder: shape,
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => _AssignmentDetailDialog(
                  item: item,
                  onSubmitted: () async {
                    if (mounted) await _load();
                  },
                ),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderColor),
                          ),
                          child: Icon(icon, color: accent, size: 34),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: const TextStyle(
                                color: _navy, fontSize: 15.5,
                                fontWeight: FontWeight.w800, height: 1.5,
                              )),
                              const SizedBox(height: 4),
                              Text('درس: $course', style: TextStyle(
                                color: _navy.withOpacity(0.75),
                                fontSize: 12.5, height: 1.65,
                              )),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.calendar_today_rounded,
                                      size: 13, color: accent),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(due, style: const TextStyle(
                                      color: _navy, fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    )),
                                  ),
                                  if (!isPlaceholder)
                                    Icon(Icons.chevron_left_rounded,
                                        size: 18, color: accent),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 0, bottom: 0, right: 0,
                    child: IgnorePointer(
                      child: Container(width: 5, color: accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AssignmentDetailDialog extends StatefulWidget {
  final Map<String, dynamic> item;
  final Future<void> Function() onSubmitted;
  const _AssignmentDetailDialog({
    required this.item,
    required this.onSubmitted,
  });
  @override
  State<_AssignmentDetailDialog> createState() =>
      _AssignmentDetailDialogState();
}

class _AssignmentDetailDialogState extends State<_AssignmentDetailDialog> {
  final _noteController = TextEditingController();
  File? _file;
  bool _submitting = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) setState(() => _file = File(picked.path));
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('خطا در انتخاب فایل: $e')));
    }
  }

  Future<void> _submit() async {
    if (_file == null && _noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('فایل یا توضیحات پاسخ را وارد کنید.')),
      );
      return;
    }
    final id = widget.item['id'];
    if (id == null) return;
    final route = ModalRoute.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final reload = widget.onSubmitted;
    setState(() => _submitting = true);
    try {
      await ApiClient.uploadMultipart(
        '/api/v1/education/assignments/$id/submit/',
        fields: {'note': _noteController.text.trim()},
        file: _file,
      );
      if (mounted && route?.isCurrent == true) Navigator.pop(context);
      await reload();
      if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('پاسخ تکلیف با موفقیت ارسال شد.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ارسال پاسخ: $e'),
            backgroundColor: Colors.red,
          ),
        );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return EducationBookDialog(
      frame: EducationBookFrame.assignments,
      rightPage: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            item['title']?.toString() ?? 'بدون عنوان',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text('درس: ${item['course'] ?? 'نامشخص'}'),
          Text('مهلت ارسال: ${item['due_at'] ?? 'تعیین نشده'}'),
          const SizedBox(height: 6),
          Text(item['description']?.toString() ?? 'توضیحاتی وجود ندارد.'),
        ],
      ),
      leftPage: item['isPlaceholder'] == true
          ? const Text('این مورد نمونه است و پس از ثبت محتوا جایگزین می‌شود.')
          : _buildResponseForm(),
    );
  }

  Widget _buildResponseForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('پاسخ تکلیف', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      TextField(
        controller: _noteController,
        maxLines: 2,
        style: const TextStyle(color: Color(0xFF382D23), fontSize: 13),
        decoration: const InputDecoration(
          hintText: 'توضیحات پاسخ (اختیاری)',
          isDense: true,
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 6),
      OutlinedButton(
        onPressed: _submitting ? null : _pickFile,
        child: const Text('انتخاب فایل'),
      ),
      if (_file != null) Text(_file!.path.split('/').last),
      ElevatedButton(
        onPressed: _submitting ? null : _submit,
        child: _submitting
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('ارسال پاسخ تکلیف'),
      ),
    ],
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
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ApiClient.get('/api/v1/education/grades/');
      if (mounted)
        setState(() {
          _items = _results(response);
          _loading = false;
        });
    } catch (e) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = 'خطا در دریافت نمرات: $e';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorView(_error!, _load);
    if (_items.isEmpty)
      return const Center(child: Text('نمره‌ای ثبت نشده است.'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        itemCount: _items.length,
        itemBuilder: (context, i) {
          final item = Map<String, dynamic>.from(_items[i] as Map);
          final course = item['course']?.toString() ?? 'درس نامشخص';
          final date = 'تاریخ ثبت: ${item['created_at'] ?? '-'}';
          final score = item['score']?.toString() ?? '-';
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              title: Text(
                course,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(date),
              trailing: Text(
                score,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
              onTap: () => _showGrade(context, course, date, score),
            ),
          );
        },
      ),
    );
  }

  void _showGrade(
    BuildContext context,
    String course,
    String date,
    String score,
  ) {
    showDialog<void>(
      context: context,
      builder: (_) => EducationBookDialog(
        frame: EducationBookFrame.grades,
        rightPage: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              course,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(date),
          ],
        ),
        leftPage: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('نمره'),
            Text(
              score,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _JalaliGrid extends StatelessWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final List<dynamic> Function(DateTime day) eventsForDay;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<DateTime> onMonthChanged;
  const _JalaliGrid({
    required this.focusedDay,
    required this.selectedDay,
    required this.eventsForDay,
    required this.onDaySelected,
    required this.onMonthChanged,
  });

  static DateTime _firstDayOf(int jy, int jm) {
    final start = DateTime(jy + 621, 3, 19);
    for (var i = 0; i < 380; i++) {
      final d = start.add(Duration(days: i));
      final j = _JalaliDate.fromDateTime(d);
      if (j.year == jy && j.month == jm && j.day == 1) return d;
    }
    return start;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final jalali = _JalaliDate.fromDateTime(focusedDay);
    final first = _firstDayOf(jalali.year, jalali.month);
    final nextFirst = jalali.month == 12
        ? _firstDayOf(jalali.year + 1, 1)
        : _firstDayOf(jalali.year, jalali.month + 1);
    final daysInMonth = nextFirst.difference(first).inDays;
    final offset = (first.weekday - 6) % 7; // شنبه = ستون اول
    final rows = ((offset + daysInMonth) + 6) ~/ 7;
    final now = DateTime.now();
    const weekdayLabels = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    return Column(children: [
      Row(children: [
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () => onMonthChanged(first.subtract(const Duration(days: 1))),
        ),
        Expanded(
          child: Text(
            '${_JalaliDate._monthNames[jalali.month - 1]} ${faDigits(jalali.year)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onMonthChanged(nextFirst),
        ),
      ]),
      Row(children: weekdayLabels.map((l) => Expanded(child: Text(l, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.blueGrey.shade600)))).toList()),
      const SizedBox(height: 6),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(child: _cell(r * 7 + c, offset, daysInMonth, first, now)),
        ]),
    ]);
  }

  Widget _cell(int i, int offset, int daysInMonth, DateTime first, DateTime now) {
    final dayNum = i - offset + 1;
    if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox(height: 42);
    final date = first.add(Duration(days: dayNum - 1));
    final selected = selectedDay != null && _sameDay(date, selectedDay!);
    final isToday = _sameDay(date, now);
    final events = eventsForDay(date);
    return InkWell(
      borderRadius: BorderRadius.circular(21),
      onTap: () => onDaySelected(date),
      child: Container(
        height: 42,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? Colors.indigo : (isToday ? Colors.indigo.withOpacity(0.3) : Colors.transparent),
        ),
        child: Stack(alignment: Alignment.center, children: [
          Text(faDigits(dayNum), style: TextStyle(fontWeight: FontWeight.bold, color: selected ? Colors.white : Colors.black)),
          if (events.isNotEmpty)
            Positioned(
              bottom: 5,
              child: Row(mainAxisSize: MainAxisSize.min, children: events.take(3).map((e) {
                final type = e is Map ? e['event_type'] : null;
                return Container(margin: const EdgeInsets.symmetric(horizontal: 1), width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: _eventColor(type?.toString())));
              }).toList()),
            ),
        ]),
      ),
    );
  }

  Color _eventColor(String? t) {
    switch (t?.toLowerCase()) {
      case 'exam': return Colors.red;
      case 'assignment': return Colors.orange;
      case 'online_class': return Colors.blue;
      case 'cultural': return Colors.purple;
      case 'holiday': return Colors.green;
      default: return Colors.indigo;
    }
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
      responseData = await ApiClient.get('/api/v1/calendar-events/unified-timeline/');
    } catch (_) {
      try {
        responseData = await ApiClient.get('/api/v1/calendar-events/');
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
          child: _JalaliGrid(
            focusedDay: _focusedDay,
            selectedDay: _selectedDay,
            eventsForDay: _getEventsForDay,
            onDaySelected: (d) { setState(() { _selectedDay = d; _focusedDay = d; }); },
            onMonthChanged: (d) { setState(() { _focusedDay = d; }); },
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

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab();
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
