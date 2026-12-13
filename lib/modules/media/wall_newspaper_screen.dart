import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../widgets/shell_router.dart';

/// صفحهٔ «روزنامه دیواری».
///
/// دادهٔ این صفحه از همان سرویس نشریه‌های مدرسه خوانده می‌شود
/// (`/api/v1/magazines/`) و هر شماره به‌صورت یک کارت با جلد، شمارهٔ
/// انتشار و عوامل تهیه نمایش داده می‌شود. محتوا فقط مربوط به همان
/// مستأجر است، چون هدر `X-Tenant-ID` در [ApiClient] ست می‌شود.
class WallNewspaperScreen extends StatefulWidget {
  const WallNewspaperScreen({super.key});

  @override
  State<WallNewspaperScreen> createState() => _WallNewspaperScreenState();
}

class _WallNewspaperScreenState extends State<WallNewspaperScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final dynamic response = await ApiClient.get('/api/v1/magazines/');
      final List<dynamic> raw;
      if (response is List) {
        raw = response;
      } else if (response is Map && response['results'] is List) {
        raw = response['results'] as List<dynamic>;
      } else {
        raw = const <dynamic>[];
      }
      if (!mounted) return;
      setState(() {
        _items = raw.whereType<Map>().map((Map item) {
          return <String, dynamic>{
            'id': item['id'],
            'title': (item['title'] ?? 'روزنامه دیواری').toString(),
            'issue_no': item['issue_no'],
            'cover': (item['cover'] ?? '').toString(),
            'staff': (item['editorial_staff'] ?? '').toString(),
            'published_at': (item['published_at'] ?? '').toString(),
          };
        }).toList(growable: false);
        _isLoading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'دریافت روزنامه‌های دیواری انجام نشد.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: ShellRouter.subpageAppBar(context, 'روزنامه دیواری'),
      backgroundColor: ShellRouter.pageBackground(context, theme),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(
                    children: <Widget>[
                      const SizedBox(height: 120),
                      Center(
                        child: Text(_error!,
                            style: TextStyle(color: theme.hintColor)),
                      ),
                    ],
                  )
                : _items.isEmpty
                    ? ListView(
                        children: <Widget>[
                          const SizedBox(height: 120),
                          Center(
                            child: Text('هنوز روزنامهٔ دیواری منتشر نشده است.',
                                style: TextStyle(color: theme.hintColor)),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (BuildContext context, int index) =>
                            _WallCard(item: _items[index]),
                      ),
      ),
    );
  }
}

class _WallCard extends StatelessWidget {
  const _WallCard({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String cover = (item['cover'] ?? '').toString();
    final String staff = (item['staff'] ?? '').toString();
    final String issue =
        item['issue_no'] == null ? '' : 'شمارهٔ ${item['issue_no']}';

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? Colors.white12
              : Colors.black12,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AspectRatio(
            aspectRatio: 16 / 9,
            child: cover.isEmpty
                ? Container(
                    color: theme.brightness == Brightness.dark
                        ? Colors.white10
                        : Colors.black12,
                    child: Icon(Icons.article_outlined,
                        size: 40, color: theme.hintColor),
                  )
                : CachedNetworkImage(
                    imageUrl: cover,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: theme.brightness == Brightness.dark
                          ? Colors.white10
                          : Colors.black12,
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: theme.brightness == Brightness.dark
                          ? Colors.white10
                          : Colors.black12,
                      child: Icon(Icons.broken_image_outlined,
                          color: theme.hintColor),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  (item['title'] ?? '').toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold, height: 1.6),
                ),
                if (issue.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(issue,
                      style: TextStyle(fontSize: 11.5, color: theme.hintColor)),
                ],
                if (staff.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text('عوامل تهیه: $staff',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: theme.hintColor)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
