import 'package:flutter/material.dart';

import '../../core/fa_format.dart';

enum AttendanceReportType {
  fullClassAttendance,
  classAbsenteesOnly,
  schoolAbsenteesByPeriod,
}

class AttendanceReportRequest {
  const AttendanceReportRequest({
    required this.type,
    required this.date,
  });

  final AttendanceReportType type;
  final JalaliDate date;
}

Future<void> showAttendanceReportsDialog({
  required BuildContext context,
  required ValueChanged<AttendanceReportRequest> onReportSelected,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => AttendanceReportsDialog(
      onReportSelected: onReportSelected,
    ),
  );
}

class AttendanceReportsEntry extends StatelessWidget {
  const AttendanceReportsEntry({
    super.key,
    required this.onReportSelected,
  });

  final ValueChanged<AttendanceReportRequest> onReportSelected;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE0F2FE),
        child: Icon(
          Icons.fact_check_outlined,
          color: Color(0xFF0369A1),
        ),
      ),
      title: const Text(
        'گزارشات حضور و غیاب',
        textAlign: TextAlign.right,
      ),
      subtitle: const Text(
        'مشاهده گزارش روزانه کلاس‌ها و غایبان مدرسه',
        textAlign: TextAlign.right,
      ),
      trailing: const Icon(Icons.chevron_left),
      onTap: () {
        showAttendanceReportsDialog(
          context: context,
          onReportSelected: onReportSelected,
        );
      },
    );
  }
}

class AttendanceReportsDialog extends StatefulWidget {
  const AttendanceReportsDialog({
    super.key,
    required this.onReportSelected,
  });

  final ValueChanged<AttendanceReportRequest> onReportSelected;

  @override
  State<AttendanceReportsDialog> createState() =>
      _AttendanceReportsDialogState();
}

class _AttendanceReportsDialogState extends State<AttendanceReportsDialog> {
  late int _selectedYear;
  late int _selectedMonth;
  late int _selectedDay;

  @override
  void initState() {
    super.initState();

    final today = JalaliDate.fromGregorian(DateTime.now());
    _selectedYear = today.year;
    _selectedMonth = today.month;
    _selectedDay = today.day;
  }

  JalaliDate get _selectedDate => JalaliDate(
        year: _selectedYear,
        month: _selectedMonth,
        day: _selectedDay,
      );

  void _changeMonth(int month) {
    final maxDay = JalaliDate.daysInMonth(
      year: _selectedYear,
      month: month,
    );

    setState(() {
      _selectedMonth = month;
      _selectedDay = _selectedDay > maxDay ? maxDay : _selectedDay;
    });
  }

  void _selectReport(AttendanceReportType type) {
    final request = AttendanceReportRequest(
      type: type,
      date: _selectedDate,
    );

    Navigator.of(context).pop();
    widget.onReportSelected(request);
  }

  @override
  Widget build(BuildContext context) {
    final monthDays = JalaliDate.daysInMonth(
      year: _selectedYear,
      month: _selectedMonth,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 24,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'حضور و غیاب',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'بستن',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'تاریخ موردنظر را انتخاب کنید',
                  style: TextStyle(
                    color: Colors.blueGrey.shade600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),

                _buildYearSelector(),
                const SizedBox(height: 16),

                const Text(
                  'ماه شمسی',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _buildMonthSelector(),
                const SizedBox(height: 20),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'روز ماه',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      faDigits(_selectedDate.toPersianString()),
                      style: const TextStyle(
                        color: Color(0xFF0369A1),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildDaysGrid(monthDays),
                const SizedBox(height: 24),

                const Divider(),
                const SizedBox(height: 8),

                _ReportOption(
                  icon: Icons.table_chart_outlined,
                  title: 'لیست کامل حضور و غیاب',
                  description:
                      'گزارش کامل یک کلاس بر اساس پایه، شعبه و زنگ‌های ثبت‌شده',
                  onTap: () => _selectReport(
                    AttendanceReportType.fullClassAttendance,
                  ),
                ),
                const SizedBox(height: 10),
                _ReportOption(
                  icon: Icons.person_off_outlined,
                  title: 'لیست فقط غایبان',
                  description:
                      'فهرست غایبان یک کلاس با جزئیات هر زنگ',
                  onTap: () => _selectReport(
                    AttendanceReportType.classAbsenteesOnly,
                  ),
                ),
                const SizedBox(height: 10),
                _ReportOption(
                  icon: Icons.groups_2_outlined,
                  title: 'لیست کل غایبین مدرسه',
                  description:
                      'گزارش تجمیعی مدرسه به تفکیک زنگ، پایه و شعبه',
                  onTap: () => _selectReport(
                    AttendanceReportType.schoolAbsenteesByPeriod,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildYearSelector() {
    return Row(
      children: [
        IconButton(
          tooltip: 'سال قبل',
          onPressed: () {
            setState(() {
              _selectedYear--;
              final maxDay = JalaliDate.daysInMonth(
                year: _selectedYear,
                month: _selectedMonth,
              );
              _selectedDay =
                  _selectedDay > maxDay ? maxDay : _selectedDay;
            });
          },
          icon: const Icon(Icons.chevron_right),
        ),
        Expanded(
          child: Center(
            child: Text(
              'سال ${faDigits(_selectedYear)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'سال بعد',
          onPressed: () {
            setState(() {
              _selectedYear++;
              final maxDay = JalaliDate.daysInMonth(
                year: _selectedYear,
                month: _selectedMonth,
              );
              _selectedDay =
                  _selectedDay > maxDay ? maxDay : _selectedDay;
            });
          },
          icon: const Icon(Icons.chevron_left),
        ),
      ],
    );
  }

  Widget _buildMonthSelector() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: JalaliDate.monthNames.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final month = index + 1;
          final isSelected = month == _selectedMonth;

          return ChoiceChip(
            label: Text(JalaliDate.monthNames[index]),
            selected: isSelected,
            selectedColor: const Color(0xFF0EA5E9),
            labelStyle: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF334155),
              fontWeight: FontWeight.w700,
            ),
            onSelected: (_) => _changeMonth(month),
          );
        },
      ),
    );
  }

  Widget _buildDaysGrid(int monthDays) {
    return Column(
      children: [
        const Row(
          children: [
            _WeekdayLabel('ش'),
            _WeekdayLabel('ی'),
            _WeekdayLabel('د'),
            _WeekdayLabel('س'),
            _WeekdayLabel('چ'),
            _WeekdayLabel('پ'),
            _WeekdayLabel('ج'),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: monthDays,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
          ),
          itemBuilder: (context, index) {
            final day = index + 1;
            final isSelected = day == _selectedDay;

            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _selectedDay = day),
              child: Ink(
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF0284C7)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    faDigits(day),
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.blueGrey,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  const _WeekdayLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.blueGrey.shade600,
          ),
        ),
      ),
    );
  }
}

class _ReportOption extends StatelessWidget {
  const _ReportOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF0369A1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: Color(0xFF64748B),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class JalaliDate {
  const JalaliDate({
    required this.year,
    required this.month,
    required this.day,
  });

  final int year;
  final int month;
  final int day;

  static const List<String> monthNames = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  static JalaliDate fromGregorian(DateTime date) {
    var gy = date.year - 1600;
    var gm = date.month - 1;
    var gd = date.day - 1;

    final gDayNo = 365 * gy +
        ((gy + 3) ~/ 4) -
        ((gy + 99) ~/ 100) +
        ((gy + 399) ~/ 400);

    const gMonthDays = <int>[
      31,
      28,
      31,
      30,
      31,
      30,
      31,
      31,
      30,
      31,
      30,
      31,
    ];

    var dayNo = gDayNo;
    for (var i = 0; i < gm; i++) {
      dayNo += gMonthDays[i];
    }

    final isGregorianLeap =
        (gy % 4 == 0 && gy % 100 != 0) || (gy % 400 == 0);

    if (gm > 1 && isGregorianLeap) {
      dayNo++;
    }

    dayNo += gd;

    var jDayNo = dayNo - 79;
    final jNp = jDayNo ~/ 12053;
    jDayNo %= 12053;

    var jy = 979 + (33 * jNp) + (4 * (jDayNo ~/ 1461));
    jDayNo %= 1461;

    if (jDayNo >= 366) {
      jy += (jDayNo - 1) ~/ 365;
      jDayNo = (jDayNo - 1) % 365;
    }

    final jm = jDayNo < 186 ? 1 + (jDayNo ~/ 31) : 7 + ((jDayNo - 186) ~/ 30);
    final jd = 1 + (jDayNo < 186 ? (jDayNo % 31) : ((jDayNo - 186) % 30));

    return JalaliDate(year: jy, month: jm, day: jd);
  }

  static bool isLeapYear(int year) {
    final a = year - (year >= 0 ? 474 : 473);
    final b = 474 + (a % 2820);
    return ((b + 38) * 682) % 2816 < 682;
  }

  static int daysInMonth({
    required int year,
    required int month,
  }) {
    if (month >= 1 && month <= 6) {
      return 31;
    }

    if (month >= 7 && month <= 11) {
      return 30;
    }

    return isLeapYear(year) ? 30 : 29;
  }

  String toPersianString() {
    return '$day ${monthNames[month - 1]} $year';
  }

  String toApiDate() {
    final monthText = month.toString().padLeft(2, '0');
    final dayText = day.toString().padLeft(2, '0');
    return '$year-$monthText-$dayText';
  }
}
