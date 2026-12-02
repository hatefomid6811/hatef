// ============================================================================
// فایل: hatef_mobile/lib/modules/announcements/announcements_screen.dart
// جایگزینی داده‌های نمایشی (Demo) با فراخوانی واقعی API سرور هاتف
// ============================================================================

import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import '../../services/announcement_offline_service.dart';

class AnnouncementItem {
  final int id;
  final String title;
  final String body;
  final String kind;
  final bool isPinned;
  final String? publishedAt;

  AnnouncementItem({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.isPinned,
    this.publishedAt,
  });

  factory AnnouncementItem.fromJson(Map<String, dynamic> json) {
    return AnnouncementItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'normal',
      isPinned: json['is_pinned'] == true,
      publishedAt: json['published_at']?.toString(),
    );
  }
}

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, required this.apiClient});
  final ApiClient apiClient;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  List<AnnouncementItem> _announcements = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchAnnouncements();
  }

  Future<void> _fetchAnnouncements() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final dataList = await AnnouncementOfflineService.getAnnouncements(
        'hatef',
      );

      setState(() {
        _announcements = dataList
            .map((item) => AnnouncementItem.fromJson(item))
            .toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        '_error = "خطا در دریافت اطلاعیه‌ها: $e";',        _loading = false;
      });
    }
  }

  IconData _getIconForKind(String kind) {
    switch (kind) {
      case 'urgent':
        return Icons.warning_amber_rounded;
      case 'circular':
        return Icons.description_outlined;
      default:
        return Icons.campaign_outlined;
    }
  }

  Color _getColorForKind(String kind, ColorScheme scheme) {
    switch (kind) {
      case 'urgent':
        return scheme.error;
      case 'circular':
        return scheme.primary;
      default:
        return scheme.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        'title: const Text("اعلانات و اخبار مدرسه")',        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _fetchAnnouncements,
            'tooltip: "بارگذاری مجدد"',          ),
        ],
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: theme.colorScheme.error)),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _fetchAnnouncements,
                            icon: const Icon(Icons.refresh),
                            'label: const Text("تلاش مجدد")',                          ),
                        ],
                      ),
                    ),
                  )
                : _announcements.isEmpty
                    '? const Center(child: Text("هیچ اطلاعیه‌ای ثبت نشده است."))',                    : RefreshIndicator(
                        onRefresh: _fetchAnnouncements,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _announcements.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final item = _announcements[index];
                            final iconColor = _getColorForKind(item.kind, theme.colorScheme);

                            return Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                leading: CircleAvatar(
                                  backgroundColor: iconColor.withOpacity(0.1),
                                  child: Icon(_getIconForKind(item.kind), color: iconColor),
                                ),
                                title: Row(
                                  children: [
                                    if (item.isPinned) ...[
                                      const Icon(Icons.push_pin, size: 16, color: Colors.amber),
                                      const SizedBox(width: 4),
                                    ],
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    item.body,
                                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                                  ),
                                ),
                                trailing: item.publishedAt != null
                                    ? Text(
                                        item.publishedAt!.substring(0, 10),
                                        style: TextStyle(fontSize: 12, color: theme.colorScheme.outline),
                                      )
                                    else
                                      null,
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}
