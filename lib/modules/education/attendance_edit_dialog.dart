import 'package:flutter/material.dart';
import 'package:hatef_mobile/services/api_client.dart';

class AttendanceEditDialog extends StatefulWidget {
  final Map<String, dynamic> attendanceRecord;
  final VoidCallback onUpdated;

  const AttendanceEditDialog({
    Key? key,
    required this.attendanceRecord,
    required this.onUpdated,
  }) : super(key: key);

  @override
  State<AttendanceEditDialog> createState() => _AttendanceEditDialogState();
}

class _AttendanceEditDialogState extends State<AttendanceEditDialog> {
  late String _selectedStatus;
  late TextEditingController _periodController;
  bool _isLoading = false;

  final Map<String, String> _statusOptions = {
    'present': 'حاضر',
    'absent': 'غایب',
    'late': 'تأخیر',
    'excused': 'غیبت موجه',
  };

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.attendanceRecord['status'] ?? 'present';
    _periodController = TextEditingController(
      text: widget.attendanceRecord['period'] ?? '',
    );
  }

  Future<void> _saveChanges() async {
    setState(() => _isLoading = true);
    try {
      final id = widget.attendanceRecord['id'];
      final response = await ApiClient.instance.put(
        '/api/v1/education/attendance/$id/',
        body: {
          'status': _selectedStatus,
          'period': _periodController.text.trim(),
        },
      );

      if (response != null && response.statusCode == 200) {
        widget.onUpdated();
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خطا در ذخیره تغییرات حضور و غیاب')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطای ارتباطی: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('ویرایش وضعیت حضور و غیاب'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            value: _selectedStatus,
            decoration: const InputDecoration(labelText: 'وضعیت حضور'),
            items: _statusOptions.entries.map((entry) {
              return DropdownMenuItem(
                value: entry.key,
                child: Text(entry.value),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedStatus = val);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _periodController,
            decoration: const InputDecoration(
              labelText: 'زنگ / دوره (Period)',
              hintText: 'مثلا زنگ اول',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('انصراف'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _saveChanges,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('ذخیره تغییرات'),
        ),
      ],
    );
  }
}
