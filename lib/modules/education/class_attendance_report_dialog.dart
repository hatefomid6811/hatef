import 'dart:convert';

import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import 'attendance_reports_dialog.dart';
import 'class_attendance_filter_dialog.dart';

/// پنجره شناور گزارش حضور و غیاب کلاس (نمایش + آماده‌سازی چاپ)
Future<void> showClassAttendanceReportDialog({
  required BuildContext context,
  required ClassAttendanceFilterParams params,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => ClassAttendanceReportDialog(params: params),
  );
}

class ClassAttendanceReportDialog extends StatefulWidget {
  const ClassAttendanceReportDialog({super.key, required this.params});

  final ClassAttendanceFilterParams params;

  @override
  State<ClassAttendanceReportDialog> createState() =>
      _ClassAttendanceReportDialogState();
}

class _ClassAttendanceReportDialogState
    extends State<ClassAttendanceReportDialog> {
  bool _loading = true;
  String? _error;

  /// رکوردهای خام از API
  List<Map<String, dynamic>> _rows = const [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // توجه: چون فیلترهای پایه/شعبه در بک‌اند قطعی نیست،
      // فعلاً فقط همان endpoint موجود را می‌خوانیم.
      // بعداً اگر بک‌اند query params داد، اینجا اضافه می‌شود.
      final dynamic response =
          await ApiClient.instance.get('/api/v1/education/attendance/');

      final list = _extractListFromResponse(response);

      // محافظه‌کارانه: رکوردها را به Map<String,dynamic> تبدیل می‌کنیم
      final normalized = <Map<String, dynamic>>[];
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          normalized.add(item);
        }
      }

      setState(() {
        _rows = normalized;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'خطا در دریافت اطلاعات حضور و غیاب.\n$e';
        _loading = false;
      });
    }
  }

  /// API ممکن است:
  /// - مستقیم List برگرداند
  /// - یا Map با کلیدهایی مثل results / data / items
  List<dynamic> _extractListFromResponse(dynamic response) {
    if (response is List) return response;

    if (response is Map<String, dynamic>) {
      for (final key in const ['results', 'data', 'items']) {
        final v = response[key];
        if (v is List) return v;
      }
    }

    return const [];
  }

  /// استخراج تاریخ (Jalali/Gregorian) به‌صورت رشته
  String _extractDate(Map<String, dynamic> row) {
    // مدل بک‌اند احتمالاً date دارد؛ اما نام دقیق در JSON ممکن است متفاوت باشد
    final v = row['date'] ?? row['day'] ?? row['attendance_date'];
    if (v == null) return '-';
    return '$v';
  }

  /// استخراج زنگ
  String _extractPeriod(Map<String, dynamic> row) {
    final v = row['period'] ?? row['bell'] ?? row['class_period'];
    if (v == null) return '-';
    return '$v';
  }

  /// استخراج وضعیت
  String _extractStatus(Map<String, dynamic> row) {
    // در مدل: present/absent/late/excused
    final v = row['status'] ?? row['state'] ?? row['attendance_status'];
    if (v == null) return '-';

    final s = '$v';
    switch (s) {
      case 'present':
        return 'حاضر';
      case 'absent':
        return 'غایب';
      case 'late':
        return 'تاخیر';
      case 'excused':
        return 'موجه';
      default:
        return s;
    }
  }

  /// استخراج شناسه یا نام دانش‌آموز
  /// چون Serializer فعلاً fields="__all__" است، ممکن است student فقط id باشد.
  /// اگر بک‌اند بعداً student_detail بدهد، اینجا توسعه می‌دهیم.
  String _extractStudent(Map<String, dynamic> row) {
    final v = row['student'] ??
        row['student_id'] ??
        row['student_name'] ??
        row['full_name'];

    if (v == null) return '-';

    // اگر student یک آبجکت بود:
    if (v is Map<String, dynamic>) {
      return '${v['full_name'] ?? v['name'] ?? v['username'] ?? v['id'] ?? '-'}';
    }

    return '$v';
  }

  /// تعداد زنگ‌های قابل نمایش: اگر مدرسه 3 زنگه باشد، ستون‌های اضافی را حذف می‌کنیم.
  /// چون قرارداد دقیق نداریم، این تابع را بر اساس بیشترین period موجود در داده‌ها حدس می‌زند.
  int _inferMaxPeriods(List<Map<String, dynamic>> rows) {
    int maxP = 5;
    int foundMax = 0;

    for (final r in rows) {
      final p = r['period'];
      if (p is int) foundMax = foundMax < p ? p : foundMax;
      if (p is String) {
        final n = int.tryParse(p);
        if (n != null) foundMax = foundMax < n ? n : foundMax;
      }
    }

    if (foundMax == 0) return maxP;
    // حداقل 3، حداکثر 5
    if (foundMax < 3) return 3;
    if (foundMax > 5) return 5;
    return foundMax;
  }

  String get _headerTitle {
    return 'گزارش حضور و غیاب — ${widget.params.grade} — شعبه ${widget.params.branch}';
  }

  @override
  Widget build(BuildContext context) {
    final maxPeriods = _inferMaxPeriods(_rows);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(context),
                const SizedBox(height: 10),
                _buildMetaRow(),
                const SizedBox(height: 14),
                Expanded(
                  child: _buildBody(maxPeriods: maxPeriods),
                ),
                const SizedBox(height: 12),
                _buildFooterButtons(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _headerTitle,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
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
    );
  }

  Widget _buildMetaRow() {
    return Row(
      children: [
        _Chip(
          label: 'تاریخ: ${widget.params.date.toPersianString()}',
          icon: Icons.event,
        ),
        const SizedBox(width: 8),
        _Chip(
          label: 'نوع گزارش: لیست کامل',
          icon: Icons.list_alt,
        ),
      ],
    );
  }

  Widget _buildBody({required int maxPeriods}) {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _fetch,
                icon: const Icon(Icons.refresh),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    if (_rows.isEmpty) {
      return const Center(
        child: Text('داده‌ای برای نمایش وجود ندارد.'),
      );
    }

    // نمایش جدولی/لیستی (محافظه‌کارانه)
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.vertical,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFFF1F5F9)),
            columns: [
              const DataColumn(label: Text('دانش‌آموز')),
              const DataColumn(label: Text('تاریخ')),
              const DataColumn(label: Text('زنگ')),
              const DataColumn(label: Text('وضعیت')),
              if (maxPeriods < 5)
                DataColumn(
                  label: Text('زنگ‌های فعال: ۱ تا $maxPeriods'),
                ),
            ],
            rows: _rows.map((r) {
              return DataRow(
                cells: [
                  DataCell(Text(_extractStudent(r))),
                  DataCell(Text(_extractDate(r))),
                  DataCell(Text(_extractPeriod(r))),
                  DataCell(Text(_extractStatus(r))),
                  if (maxPeriods < 5) const DataCell(Text('—')),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildFooterButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _fetch,
            icon: const Icon(Icons.sync),
            label: const Text('به‌روزرسانی'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0EA5E9),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: _rows.isEmpty ? null : _onPrintPressed,
            icon: const Icon(Icons.print),
            label: const Text(
              'پرینت / خروجی',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }

  void _onPrintPressed() {
    // در این پارت فقط خروجی چاپ را "آماده" می‌کنیم.
    // چون پکیج چاپ (مثلاً printing) در فایل‌های موجود تایید نشده،
    // فعلاً HTML تولید می‌کنیم و در یک دیالوگ نمایش می‌دهیم تا در پارت بعدی
    // به WebView/printing/PDF متصل شود.
    final html = _buildPrintableHtml(
      title: _headerTitle,
      dateText: widget.params.date.toPersianString(),
      rows: _rows,
    );

    showDialog<void>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('خروجی آماده چاپ (HTML)'),
          content: SizedBox(
            width: 650,
            child: SingleChildScrollView(
              child: SelectableText(html),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('بستن'),
            ),
          ],
        ),
      ),
    );
  }

  String _buildPrintableHtml({
    required String title,
    required String dateText,
    required List<Map<String, dynamic>> rows,
  }) {
    String esc(String s) => const HtmlEscape().convert(s);

    final buffer = StringBuffer();
    buffer.writeln('<!doctype html>');
    buffer.writeln('<html lang="fa" dir="rtl">');
    buffer.writeln('<head>');
    buffer.writeln('<meta charset="utf-8"/>');
    buffer.writeln('<meta name="viewport" content="width=device-width,initial-scale=1"/>');
    buffer.writeln('<title>${esc(title)}</title>');
    buffer.writeln('''
<style>
body{font-family:Tahoma,Arial,sans-serif;margin:24px;color:#0f172a}
h1{font-size:18px;margin:0 0 6px 0}
.meta{color:#475569;margin:0 0 16px 0;font-size:13px}
table{width:100%;border-collapse:collapse}
th,td{border:1px solid #e2e8f0;padding:8px;font-size:13px}
th{background:#f1f5f9;text-align:right}
</style>
''');
    buffer.writeln('</head>');
    buffer.writeln('<body>');
    buffer.writeln('<h1>${esc(title)}</h1>');
    buffer.writeln('<div class="meta">تاریخ گزارش: ${esc(dateText)}</div>');
    buffer.writeln('<table>');
    buffer.writeln('<thead><tr>'
        '<th>دانش‌آموز</th>'
        '<th>تاریخ</th>'
        '<th>زنگ</th>'
        '<th>وضعیت</th>'
        '</tr></thead>');
    buffer.writeln('<tbody>');

    for (final r in rows) {
      final student = esc(_extractStudent(r));
      final date = esc(_extractDate(r));
      final period = esc(_extractPeriod(r));
      final status = esc(_extractStatus(r));

      buffer.writeln('<tr>'
          '<td>$student</td>'
          '<td>$date</td>'
          '<td>$period</td>'
          '<td>$status</td>'
          '</tr>');
    }

    buffer.writeln('</tbody></table>');
    buffer.writeln('</body></html>');
    return buffer.toString();
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF334155)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
