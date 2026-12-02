import 'package:flutter/material.dart';
import '../../services/api_client.dart';
import 'sports_group_create_screen.dart';

// زمینه پیام‌رسان با واترمارک کم‌رنگ.
Widget buildChatBackground(BuildContext context, Widget child) {
  final isDarkMode = Theme.of(context).brightness == Brightness.dark;

  return Container(
    decoration: BoxDecoration(
      color: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF4F6F8),
      image: DecorationImage(
        image: const AssetImage('assets/images/hatef_logo.webp'),
        repeat: ImageRepeat.repeat,
        colorFilter: ColorFilter.mode(
          Colors.white.withOpacity(isDarkMode ? 0.02 : 0.04),
          BlendMode.dstIn,
        ),
      ),
    ),
    child: child,
  );
}

/// میانبر ساخت گروه یا کانال ورزشی؛ در سربرگ صفحه پیام‌ها قرار می‌گیرد.
Widget buildSportsTeacherGroupActionCard(BuildContext context) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF0F172A),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2)),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const SportsGroupCreateScreen()));
          },
          icon: const Icon(Icons.group_add, color: Colors.white, size: 20),
          label: const Text('ساخت گروه/کانال ورزشی', style: TextStyle(color: Colors.white, fontSize: 13)),
        ),
        const Text('میز کار دبیر ورزش', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    ),
  );
}

/// صفحهٔ پیام‌ها: فهرست گفتگوها و کانال‌های مدرسه.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _threads = <Map<String, dynamic>>[];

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
      final dynamic data = await ApiClient.instance.get('/api/v1/messages/threads/');
      final List<dynamic> raw = data is List
          ? data
          : (data is Map && data['results'] is List)
              ? data['results'] as List
              : <dynamic>[];
      setState(() {
        _threads = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'خطا در دریافت گفتگوها: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('پیام‌ها'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'بارگذاری مجدد',
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: buildChatBackground(
        context,
        Column(
          children: [
            buildSportsTeacherGroupActionCard(context),
            Expanded(child: _buildBody(theme)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }
    if (_threads.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.forum_outlined, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text('هنوز گفتگویی ندارید', style: theme.textTheme.titleMedium),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: _threads.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final t = _threads[index];
          final title = (t['title'] ?? t['name'] ?? 'گفتگو').toString();
          final subtitle = (t['last_message'] ?? t['preview'] ?? '').toString();
          final unread = t['unread_count'] is int ? t['unread_count'] as int : 0;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(Icons.chat_bubble_outline,
                  color: theme.colorScheme.onPrimaryContainer),
            ),
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: subtitle.isEmpty
                ? null
                : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: unread > 0
                ? Badge(label: Text('$unread'))
                : const Icon(Icons.chevron_left),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('گفتگو «$title» به‌زودی فعال می‌شود.')),
              );
            },
          );
        },
      ),
    );
  }
}
