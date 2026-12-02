import 'package:flutter/material.dart';
import 'attendance_reports_dialog.dart';

class ClassAttendanceFilterParams {
  const ClassAttendanceFilterParams({
    required this.date,
    required this.grade,
    required this.branch,
    required this.reportType,
  });

  final JalaliDate date;
  final String grade;
  final String branch;
  final AttendanceReportType reportType;
}

Future<void> showClassAttendanceFilterDialog({
  required BuildContext context,
  required JalaliDate selectedDate,
  required AttendanceReportType reportType,
  required ValueChanged<ClassAttendanceFilterParams> onSubmitted,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => ClassAttendanceFilterDialog(
      selectedDate: selectedDate,
      reportType: reportType,
      onSubmitted: onSubmitted,
    ),
  );
}

class ClassAttendanceFilterDialog extends StatefulWidget {
  const ClassAttendanceFilterDialog({
    super.key,
    required this.selectedDate,
    required this.reportType,
    required this.onSubmitted,
  });

  final JalaliDate selectedDate;
  final AttendanceReportType reportType;
  final ValueChanged<ClassAttendanceFilterParams> onSubmitted;

  @override
  State<ClassAttendanceFilterDialog> createState() =>
      _ClassAttendanceFilterDialogState();
}

class _ClassAttendanceFilterDialogState
    extends State<ClassAttendanceFilterDialog> {
  final _formKey = GlobalKey<FormState>();

  // مقادیر نمونه برای پایه‌ها و شعب استاندارد؛ در صورت اتصال به API از لیست سرور خوانده می‌شود
  final List<String> _grades = const [
    'پایه هفتم',
    'پایه هشتم',
    'پایه نهم',
    'پایه دهم',
    'پایه یازدهم',
    'پایه دوازدهم',
  ];

  final List<String> _branches = const [
    'الف',
    'ب',
    'ج',
    'د',
  ];

  late String _selectedGrade;
  late String _selectedBranch;

  @override
  void initState() {
    super.initState();
    _selectedGrade = _grades.first;
    _selectedBranch = _branches.first;
  }

  String get _reportTitle {
    switch (widget.reportType) {
      case AttendanceReportType.fullClassAttendance:
        return 'لیست کامل حضور و غیاب کلاس';
      case AttendanceReportType.classAbsenteesOnly:
        return 'لیست فقط غایبان کلاس';
      case AttendanceReportType.schoolAbsenteesByPeriod:
        return 'لیست کل غایبین مدرسه';
    }
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final params = ClassAttendanceFilterParams(
        date: widget.selectedDate,
        grade: _selectedGrade,
        branch: _selectedBranch,
        reportType: widget.reportType,
      );

      Navigator.of(context).pop();
      widget.onSubmitted(params);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _reportTitle,
                          style: const TextStyle(
                            fontSize: 18,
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
                    'تاریخ انتخاب‌شده: ${widget.selectedDate.toPersianString()}',
                    style: TextStyle(
                      color: Colors.blueGrey.shade600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // انتخاب پایه
                  const Text(
                    'انتخاب پایه تحصیلی',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedGrade,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    items: _grades
                        .map(
                          (grade) => DropdownMenuItem(
                            value: grade,
                            child: Text(grade),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedGrade = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // انتخاب شعبه
                  const Text(
                    'انتخاب شعبه / کلاس',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedBranch,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    items: _branches
                        .map(
                          (branch) => DropdownMenuItem(
                            value: branch,
                            child: Text('شعبه $branch'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedBranch = val);
                      }
                    },
                  ),
                  const SizedBox(height: 24),

                  // دکمه تأیید و نمایش گزارش
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _submit,
                    icon: const Icon(Icons.search_rounded),
                    label: const Text(
                      'مشاهده گزارش و صدور لیست',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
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
