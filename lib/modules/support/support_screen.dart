import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../widgets/shell_router.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _tickets = [];

  static const _statusLabels = {
    "open": "باز",
    "in_progress": "در حال بررسی",
    "resolved": "حل‌شده",
    "closed": "بسته شده",
  };

  static const _statusColors = {
    "open": Colors.orange,
    "in_progress": Colors.blue,
    "resolved": Colors.green,
    "closed": Colors.grey,
  };

  @override
  void initState() {
    super.initState();
    _fetchTickets();
  }

  Future<void> _fetchTickets() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiClient.instance.get('/api/v1/support/tickets/');
      setState(() {
        _tickets = response is List ? response : (response['results'] ?? []);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'خطا در بارگذاری تیکت‌ها: $e';
      });
    }
  }

  Future<void> _createTicketDialog() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    String selectedCategory = 'technical';
    String selectedPriority = 'medium';

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ثبت تیکت پشتیبانی جدید'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'موضوع تیکت'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'شرح مشکل یا درخواست'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedCategory,
                items: const [
                  DropdownMenuItem(value: 'technical', child: Text('فنی')),
                  DropdownMenuItem(value: 'account', child: Text('حساب کاربری')),
                  DropdownMenuItem(value: 'billing', child: Text('مالی')),
                  DropdownMenuItem(value: 'feature', child: Text('درخواست قابلیت')),
                  DropdownMenuItem(value: 'other', child: Text('سایر')),
                ],
                onChanged: (val) {
                  if (val != null) selectedCategory = val;
                },
                decoration: const InputDecoration(labelText: 'دسته‌بندی'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedPriority,
                items: const [
                  DropdownMenuItem(value: 'low', child: Text('کم')),
                  DropdownMenuItem(value: 'medium', child: Text('متوسط')),
                  DropdownMenuItem(value: 'high', child: Text('زیاد')),
                  DropdownMenuItem(value: 'urgent', child: Text('فوری')),
                ],
                onChanged: (val) {
                  if (val != null) selectedPriority = val;
                },
                decoration: const InputDecoration(labelText: 'اولویت'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (titleController.text.trim().isEmpty || descController.text.trim().isEmpty) {
                return;
              }
              Navigator.pop(context);
              try {
                await ApiClient.instance.post('/api/v1/support/tickets/', {
                  'title': titleController.text.trim(),
                  'description': descController.text.trim(),
                  'category': selectedCategory,
                  'priority': selectedPriority,
                });
                _fetchTickets();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تیکت شما با موفقیت ثبت شد.')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('خطا در ثبت تیکت: $e')),
                );
              }
            },
            child: const Text('ارسال'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        // داخل پوستهٔ اصلی هدر ثابت هاتف هست؛ فقط دکمهٔ تازه‌سازی می‌ماند.
        appBar: ShellRouter.insideShell(context)
            ? AppBar(
                toolbarHeight: 44,
                backgroundColor: Colors.transparent,
                elevation: 0,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _fetchTickets,
                  ),
                ],
              )
            : AppBar(
                title: const Text('پشتیبانی و تیکت‌ها'),
                backgroundColor: Colors.indigo,
                actions: [
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _fetchTickets,
                  ),
                ],
              ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? Center(child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)))
                : _tickets.isEmpty
                    ? const Center(child: Text('هیچ تیکتی ثبت نشده است.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _tickets.length,
                        itemBuilder: (context, index) {
                          final ticket = _tickets[index];
                          final status = ticket['status'] ?? 'open';
                          final statusLabel = _statusLabels[status] ?? status;
                          final statusColor = _statusColors[status] ?? Colors.grey;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(
                                ticket['title'] ?? 'بدون موضوع',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                ticket['description'] ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Chip(
                                label: Text(statusLabel, style: const TextStyle(color: Colors.white, fontSize: 12)),
                                backgroundColor: statusColor,
                              ),
                            ),
                          );
                        },
                      ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: Colors.indigo,
          onPressed: _createTicketDialog,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      );
}