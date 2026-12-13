import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_header.dart';
import '../support/support_screen.dart';

/// روزنامه دیواری
///
/// چیدمان از بالا به پایین:
/// هدر مدرسه + نوار متحرک ← ردیف بالای محتوا (دایرهٔ «آرشیو» سمت راست،
/// کادر مستطیلی «عوامل تهیه و تنظیم» سمت چپ) ← تصویر نهایی روزنامه دیواری
/// (آخرین شمارهٔ منتشرشده) ← نوار پایین مشترک.
class WallNewspaperScreen extends StatefulWidget {
  const WallNewspaperScreen({super.key});

  @override
  State<WallNewspaperScreen> createState() => _WallNewspaperScreenState();
}

class _WallNewspaperScreenState extends State<WallNewspaperScreen> {
  bool _loading = true;
  String? _error;

  /// همهٔ شماره‌ها؛ عنصر صفر = آخرین شماره.
  List<Map<String, dynamic>> _issues = const <Map<String, dynamic>>[];

  /// شمارهٔ نمایش‌داده‌شده در تصویر اصلی.
  int _selectedIndex = 0;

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
      final response = await ApiClient.get('/api/v1/magazines/');
      final rows = <Map<String, dynamic>>[];
      if (response is List) {
        for (final item in response) {
          if (item is Map) rows.add(Map<String, dynamic>.from(item));
        }
      } else if (response is Map && response['results'] is List) {
        for (final item in response['results'] as List) {
          if (item is Map) rows.add(Map<String, dynamic>.from(item));
        }
      }
      if (!mounted) return;
      setState(() {
        _issues = rows;
        _selectedIndex = 0;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'دریافت روزنامه دیواری ناموفق بود.';
      });
    }
  }

  Map<String, dynamic>? get _current =>
      _issues.isEmpty || _selectedIndex >= _issues.length
          ? null
          : _issues[_selectedIndex];

  String _absolute(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    final base = ApiClient.baseUrl;
    return value.startsWith('/') ? '$base$value' : '$base/$value';
  }

  /// تصویر اصلی: جلد رندرشدهٔ سرور، در نبود آن صفحهٔ اول، در نبود آن فایل PDF.
  String get _mainImageUrl {
    final item = _current;
    if (item == null) return '';
    final id = item['id']?.toString();
    final cover = _absolute(item['cover']?.toString());
    if (cover.isNotEmpty) return cover;
    if (id != null && id.isNotEmpty) {
      return '${ApiClient.baseUrl}/api/v1/magazines/$id/cover/';
    }
    return '';
  }

  String get _staffInfo {
    final item = _current;
    final staff = (item?['editorial_staff']?.toString() ?? '').trim();
    return staff.isNotEmpty ? staff : 'تیم رسانه مدرسه';
  }

  String get _mainTitle {
    final item = _current;
    final title = (item?['title']?.toString() ?? '').trim();
    return title.isNotEmpty ? title : 'روزنامه دیواری مدرسه';
  }

  String get _issueLabel {
    final item = _current;
    final no = item?['issue_no']?.toString();
    return no == null || no.isEmpty ? '' : 'شماره $no';
  }

  void _openArchive() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Container(
          constraints: const BoxConstraints(maxHeight: 420),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.archive_outlined),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'آرشیو روزنامه‌های دیواری',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              const Divider(height: 1),
              Expanded(
                child: _issues.isEmpty
                    ? const Center(child: Text('آرشیوی موجود نیست.'))
                    : ListView.separated(
                        itemCount: _issues.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = _issues[index];
                          final no = item['issue_no']?.toString();
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.article_outlined),
                            title: Text(
                              item['title']?.toString() ?? 'بدون عنوان',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: no == null ? null : Text('شماره $no'),
                            trailing: index == _selectedIndex
                                ? const Icon(Icons.check_circle, size: 18)
                                : null,
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              setState(() => _selectedIndex = index);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? theme.scaffoldBackgroundColor : const Color(0xFFF5F6F8),
      appBar: SchoolHeader(
        title: 'روزنامه دیواری',
        onSupportTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SupportScreen()),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: <Widget>[
                  // ردیف بالا: آرشیو (راست) + کادر عوامل (چپ)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: _StaffInfoBox(text: _staffInfo)),
                      const SizedBox(width: 12),
                      _ArchiveCircle(onTap: _openArchive),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // تصویر نهایی روزنامه دیواری
                  if (_error != null)
                    _MessageBox(text: _error!, icon: Icons.cloud_off)
                  else if (_issues.isEmpty)
                    const _MessageBox(
                      text: 'هنوز روزنامه دیواری‌ای منتشر نشده است.',
                      icon: Icons.article_outlined,
                    )
                  else
                    _NewspaperCard(
                      title: _mainTitle,
                      issueLabel: _issueLabel,
                      imageUrl: _mainImageUrl,
                    ),
                ],
              ),
            ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 4,
        onTap: (_) => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// دایرهٔ «آرشیو» در گوشهٔ بالا-راست.
class _ArchiveCircle extends StatelessWidget {
  const _ArchiveCircle({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Ink(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: <Color>[primary, primary.withOpacity(0.72)],
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: primary.withOpacity(0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(Icons.archive_outlined, color: Colors.white, size: 26),
                  SizedBox(height: 2),
                  Text(
                    'آرشیو',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// کادر مستطیلی «عوامل تهیه و تنظیم».
class _StaffInfoBox extends StatelessWidget {
  const _StaffInfoBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.25 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.edit_note_rounded,
              color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'عوامل تهیه و تنظیم',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// کارت تصویر نهایی روزنامه دیواری.
class _NewspaperCard extends StatelessWidget {
  const _NewspaperCard({
    required this.title,
    required this.issueLabel,
    required this.imageUrl,
  });

  final String title;
  final String issueLabel;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? theme.colorScheme.surface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.07),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (issueLabel.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          issueLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.newspaper, color: theme.colorScheme.primary),
              ],
            ),
          ),
          const Divider(height: 1),
          AspectRatio(
            aspectRatio: 3 / 4,
            child: imageUrl.isEmpty
                ? const _MessageBox(
                    text: 'تصویری برای این شماره ثبت نشده است.',
                    icon: Icons.image_not_supported_outlined,
                  )
                : CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.contain,
                    placeholder: (_, __) =>
                        const Center(child: CircularProgressIndicator()),
                    errorWidget: (_, __, ___) => const _MessageBox(
                      text: 'بارگذاری تصویر ناموفق بود.',
                      icon: Icons.broken_image_outlined,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MessageBox extends StatelessWidget {
  const _MessageBox({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 34, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
