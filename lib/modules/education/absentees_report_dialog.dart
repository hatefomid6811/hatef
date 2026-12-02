import 'package:flutter/material.dart';
import 'package:hatef_mobile/services/api_client.dart'; // فرض بر وجود ApiClient پروژه

class AbsenteesReportDialog extends StatefulWidget {
  final String dateStr; // تاریخ انتخابی (مثلا Jalali یا میلادی به صورت رشته)

  const AbsenteesReportDialog({Key? key, required this.dateStr}) : super(key: key);

  @override
  State<AbsenteesReportDialog> createState() => _AbsenteesReportDialogState();
}

class _AbsenteesReportDialogState extends State<AbsenteesReportDialog> {
  bool _isLoading = true;
  List<dynamic> _absenteesList = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchAbsenteesData();
  }

  Future<void> _fetchAbsenteesData() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      // فراخوانی API حضور و غیاب با فیلتر تاریخ و وضعیت غایب
      final response = await ApiClient.instance.get(
        '/api/v1/education/attendance/?date=${widget.dateStr}&status=absent',
      );

      if (response != null) {
        List<dynamic> data = [];
        if (response is List) {
          data = response;
        } else if (response is Map && response.containsKey('results')) {
          data = response['results'];
        }

        setState(() {
          _absenteesList = data;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'پاسخی از سرور دریافت نشد.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'خطا در ارتباط با سرور: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('گزارش غایبان - ${widget.dateStr}'),
      content: SizedBox(
        width: double.maxFinite,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? Center(child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)))
                : _absenteesList.isEmpty
                    ? const Center(child: Text('هیچ غیبتی برای این تاریخ ثبت نشده است.'))
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: _absenteesList.length,
                        itemBuilder: (context, index) {
                          final item = _absenteesList[index];
                          
                          // استخراج امن اطلاعات با انعطاف‌پذیری در کلیدها
                          final studentName = item['student_name'] ?? 
                                              item['student']?['full_name'] ?? 
                                              'دانش‌آموز #${item['student_id'] ?? item['student'] ?? ''}';
                          
                          final period = item['period'] ?? 'نامشخص';
                          final status = item['status'] ?? 'absent';
                          final isNotified = item['is_notified'] ?? false;

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Colors.redAccent,
                                child: Icon(Icons.person_off, color: Colors.white, size: 20),
                              ),
                              title: Text(
                                studentName.toString(),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text('زنگ تفکیکی: $period | وضعیت: $status'),
                              trailing: Chip(
                                label: Text(
                                  isNotified ? 'اطلاع‌رسانی شده' : 'عدم ارسال',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isNotified ? Colors.green[800] : Colors.orange[800],
                                  ),
                                ),
                                backgroundColor: isNotified ? Colors.green[100] : Colors.orange[100],
                              ),
                            ),
                          );
                        },
                      ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('بستن'),
        ),
      ],
    );
  }
}
