import 'package:flutter/material.dart';
import '../../../services/api_client.dart';

class SendMessageDialog extends StatefulWidget {
  final ApiClientInstance apiClient;
  final int threadId;

  const SendMessageDialog({
    super.key,
    required this.apiClient,
    required this.threadId,
  });

  @override
  State<SendMessageDialog> createState() => _SendMessageDialogState();
}

class _SendMessageDialogState extends State<SendMessageDialog> {
  final _formKey = GlobalKey<FormState>();
  final _bodyController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _submitMessage() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      await ApiClient.instance.post('/api/v1/messages/', {
        'thread': widget.threadId,
        'body': _bodyController.text.trim(),
      });

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('پیام با موفقیت ارسال شد.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ارسال پیام: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('ارسال پاسخ / پیام جدید'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _bodyController,
                decoration: const InputDecoration(
                  labelText: 'متن پیام',
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'لطفاً متن پیام را وارد کنید'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed:
              _isSubmitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('انصراف'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submitMessage,
          child: _isSubmitting
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('ارسال'),
        ),
      ],
    );
  }
}
