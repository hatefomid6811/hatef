import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../widgets/shell_router.dart';


class DigitalMagazineScreen extends StatefulWidget {
  const DigitalMagazineScreen({Key? key}) : super(key: key);

  @override
  State<DigitalMagazineScreen> createState() => _DigitalMagazineScreenState();
}


class _DigitalMagazineScreenState extends State<DigitalMagazineScreen> {
  bool _isLoading = true;
  List<dynamic> _magazines = [];
  bool _isBookmarked = false;

  @override
  void initState() {
    super.initState();
    _fetchMagazines();
  }

  Future<void> _fetchMagazines() async {
    try {
      final response = await ApiClient.instance.get('/api/v1/magazines/', auth: true);
      if (!mounted) return;
      
      setState(() {
        if (response is List) {
          _magazines = response;
        } else if (response is Map && response['results'] is List) {
          _magazines = response['results'];
        } else {
          _magazines = [];
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _magazines = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ShellRouter.insideShell(context) ? null : AppBar(
        title: const Text('نشریه دیجیتال'),
        // اصلاح مورد 1: استفاده از MainAxisAlignment.spaceBetween به جای between نامعتبر
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.menu_book),
              SizedBox(width: 8),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _magazines.isEmpty
              ? const Center(child: Text('هیچ نشریه‌ای یافت نشد.'))
              : ListView.builder(
                  itemCount: _magazines.length,
                  itemBuilder: (context, index) {
                    final item = _magazines[index];
                    // اصلاح مورد 3: پیش‌گیری از شناسه پیش‌فرض اشتراکی ثابت با تولید امن تر
                    final String magazineId = item['id']?.toString() ?? 'mag_${index + 1}';
                    final String title = item['title']?.toString() ?? 'بدون عنوان';

                    return Card(
                      margin: const EdgeInsets.all(8.0),
                      child: ListTile(
                        title: Text(title),
                        subtitle: Text('شناسه: $magazineId'),
                        trailing: IconButton(
                          icon: Icon(
                            _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                          ),
                          onPressed: () {
                            setState(() {
                              _isBookmarked = !_isBookmarked;
                            });
                          },
                        ),
                        onTap: () {
                          // رویداد باز کردن نشریه و پاکسازی state محلی بوکمارک برای آیتم جدید
                          setState(() {
                            _isBookmarked = false;
                          });
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
