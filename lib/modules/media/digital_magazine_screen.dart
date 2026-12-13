import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_client.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_header.dart';
import '../support/support_screen.dart';

/// نشریه دیجیتال
///
/// چیدمان: هدر مدرسه + نوار متحرک ← صفحه‌خوان با انیمیشن ورق‌خوردن و
/// فلش‌های ناوبری دو طرف ← دکمهٔ «ذخیره» پایین-چپ و «فهرست» پایین-راست
/// ← نوار پایین مشترک.
class DigitalMagazineScreen extends StatefulWidget {
  const DigitalMagazineScreen({super.key});

  @override
  State<DigitalMagazineScreen> createState() => _DigitalMagazineScreenState();
}

class _DigitalMagazineScreenState extends State<DigitalMagazineScreen> {
  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _issues = const <Map<String, dynamic>>[];
  int _issueIndex = 0;

  List<Map<String, dynamic>> _pages = const <Map<String, dynamic>>[];
  bool _pagesLoading = false;

  final PageController _pageController = PageController();
  int _pageIndex = 0;

  /// شناسهٔ شماره‌هایی که کاربر ذخیره (نشان‌گذاری) کرده است.
  Set<String> _savedIssues = <String>{};
  static const String _prefsKey = 'digital_magazine_saved_issues';

  @override
  void initState() {
    super.initState();
    _restoreBookmarks();
    _loadIssues();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _restoreBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_prefsKey) ?? const <String>[];
      if (!mounted) return;
      setState(() => _savedIssues = raw.toSet());
    } catch (_) {
      // بی‌اهمیت: نشان‌گذاری فقط محلی است.
    }
  }

  Future<void> _persistBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, _savedIssues.toList());
    } catch (_) {
      // بی‌اهمیت.
    }
  }

  Future<void> _loadIssues() async {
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
        _issueIndex = 0;
        _loading = false;
      });
      if (rows.isNotEmpty) await _loadPages(rows.first);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'دریافت نشریه دیجیتال ناموفق بود.';
      });
    }
  }

  String _absolute(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    final base = ApiClient.baseUrl;
    return value.startsWith('/') ? '$base$value' : '$base/$value';
  }

  Future<void> _loadPages(Map<String, dynamic> issue) async {
    final id = issue['id']?.toString();
    if (id == null || id.isEmpty) return;
    setState(() {
      _pagesLoading = true;
      _pages = const <Map<String, dynamic>>[];
      _pageIndex = 0;
    });
    try {
      final response = await ApiClient.get('/api/v1/magazines/$id/pages/');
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
      rows.sort((a, b) {
        final na = int.tryParse(a['page_number']?.toString() ?? '') ?? 0;
        final nb = int.tryParse(b['page_number']?.toString() ?? '') ?? 0;
        return na.compareTo(nb);
      });
      if (!mounted) return;
      setState(() {
        _pages = rows;
        _pagesLoading = false;
      });
      if (_pageController.hasClients) _pageController.jumpToPage(0);
    } catch (_) {
      if (!mounted) return;
      setState(() => _pagesLoading = false);
    }
  }

  Map<String, dynamic>? get _currentIssue =>
      _issues.isEmpty || _issueIndex >= _issues.length
          ? null
          : _issues[_issueIndex];

  String get _currentIssueId => _currentIssue?['id']?.toString() ?? '';

  bool get _isSaved => _savedIssues.contains(_currentIssueId);

  /// تصویرهای قابل نمایش: صفحات رندرشده؛ در نبود آن‌ها جلد.
  List<String> get _imageUrls {
    final urls = <String>[];
    for (final page in _pages) {
      final url = _absolute(page['image']?.toString());
      if (url.isNotEmpty) urls.add(url);
    }
    if (urls.isNotEmpty) return urls;
    final cover = _absolute(_currentIssue?['cover']?.toString());
    if (cover.isNotEmpty) return <String>[cover];
    if (_currentIssueId.isNotEmpty) {
      return <String>['${ApiClient.baseUrl}/api/v1/magazines/$_currentIssueId/cover/'];
    }
    return const <String>[];
  }

  int get _totalPages {
    final declared = int.tryParse(_currentIssue?['page_count']?.toString() ?? '');
    if (declared != null && declared > 0) return declared;
    return _imageUrls.length;
  }

  void _toggleSave() {
    final id = _currentIssueId;
    if (id.isEmpty) return;
    setState(() {
      if (_savedIssues.contains(id)) {
        _savedIssues.remove(id);
      } else {
        _savedIssues.add(id);
      }
    });
    _persistBookmarks();
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(_isSaved ? 'این شماره ذخیره شد.' : 'این شماره از ذخیره‌ها حذف شد.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _goToPage(int index) {
    final urls = _imageUrls;
    if (urls.isEmpty) return;
    final target = index.clamp(0, urls.length - 1);
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
    );
  }

  void _openTableOfContents() {
    final urls = _imageUrls;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Container(
          constraints: const BoxConstraints(maxHeight: 440),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(Icons.list_alt_rounded),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'فهرست صفحات',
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
                child: urls.isEmpty
                    ? const Center(child: Text('صفحه‌ای برای نمایش نیست.'))
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1,
                        ),
                        itemCount: urls.length,
                        itemBuilder: (context, index) {
                          final active = index == _pageIndex;
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              _goToPage(index);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: active
                                    ? Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withOpacity(0.12)
                                    : null,
                                border: Border.all(
                                  color: active
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                          .dividerColor
                                          .withOpacity(0.5),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  'صفحه ${index + 1}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: active
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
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

  void _openIssuePicker() {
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
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'شماره‌های نشریه',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  itemCount: _issues.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = _issues[index];
                    final no = item['issue_no']?.toString();
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.menu_book_outlined),
                      title: Text(
                        item['title']?.toString() ?? 'بدون عنوان',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: no == null ? null : Text('شماره $no'),
                      trailing: index == _issueIndex
                          ? const Icon(Icons.check_circle, size: 18)
                          : null,
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        setState(() => _issueIndex = index);
                        _loadPages(item);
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
    final urls = _imageUrls;

    return Scaffold(
      backgroundColor:
          isDark ? theme.scaffoldBackgroundColor : const Color(0xFFF5F6F8),
      appBar: SchoolHeader(
        title: 'نشریه دیجیتال',
        onSupportTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const SupportScreen()),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error!, textAlign: TextAlign.center),
                  ),
                )
              : _issues.isEmpty
                  ? const Center(child: Text('هنوز نشریه‌ای منتشر نشده است.'))
                  : Column(
                      children: <Widget>[
                        _IssueBar(
                          title: _currentIssue?['title']?.toString() ??
                              'نشریه دیجیتال',
                          issueNo: _currentIssue?['issue_no']?.toString(),
                          onTap: _issues.length > 1 ? _openIssuePicker : null,
                        ),
                        Expanded(
                          child: _pagesLoading
                              ? const Center(child: CircularProgressIndicator())
                              : urls.isEmpty
                                  ? const Center(
                                      child: Text('صفحه‌ای برای نمایش نیست.'),
                                    )
                                  : Stack(
                                      children: <Widget>[
                                        PageView.builder(
                                          controller: _pageController,
                                          itemCount: urls.length,
                                          onPageChanged: (index) =>
                                              setState(() => _pageIndex = index),
                                          itemBuilder: (context, index) {
                                            return _FlipPage(
                                              controller: _pageController,
                                              index: index,
                                              imageUrl: urls[index],
                                            );
                                          },
                                        ),
                                        // فلش‌های ناوبری دو طرف
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: _NavArrow(
                                            icon: Icons.chevron_right_rounded,
                                            enabled: _pageIndex > 0,
                                            onTap: () => _goToPage(_pageIndex - 1),
                                          ),
                                        ),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: _NavArrow(
                                            icon: Icons.chevron_left_rounded,
                                            enabled: _pageIndex < urls.length - 1,
                                            onTap: () => _goToPage(_pageIndex + 1),
                                          ),
                                        ),
                                        // شمارهٔ صفحه
                                        Positioned(
                                          bottom: 8,
                                          left: 0,
                                          right: 0,
                                          child: Center(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withOpacity(0.55),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                '${_pageIndex + 1} از ${_totalPages > 0 ? _totalPages : urls.length}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                        ),
                        // دکمه‌های پایین: ذخیره (چپ) و فهرست (راست)
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _toggleSave,
                                    icon: Icon(
                                      _isSaved
                                          ? Icons.bookmark
                                          : Icons.bookmark_border,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _isSaved ? 'ذخیره شد' : 'ذخیره',
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding:
                                          const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: _openTableOfContents,
                                    icon: const Icon(Icons.list_alt_rounded,
                                        size: 18),
                                    label: const Text(
                                      'فهرست',
                                      style: TextStyle(fontSize: 12.5),
                                    ),
                                    style: FilledButton.styleFrom(
                                      padding:
                                          const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 4,
        onTap: (_) => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// نوار عنوان شمارهٔ جاری.
class _IssueBar extends StatelessWidget {
  const _IssueBar({required this.title, this.issueNo, this.onTap});

  final String title;
  final String? issueNo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: theme.colorScheme.surface,
        child: Row(
          children: <Widget>[
            Icon(Icons.menu_book_rounded,
                size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                issueNo == null || issueNo!.isEmpty
                    ? title
                    : '$title • شماره $issueNo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (onTap != null) const Icon(Icons.expand_more, size: 18),
          ],
        ),
      ),
    );
  }
}

/// فلش ناوبری کنار صفحه.
class _NavArrow extends StatelessWidget {
  const _NavArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: Colors.black.withOpacity(enabled ? 0.42 : 0.14),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              icon,
              size: 26,
              color: Colors.white.withOpacity(enabled ? 1 : 0.5),
            ),
          ),
        ),
      ),
    );
  }
}

/// یک صفحه با انیمیشن ورق‌خوردن (چرخش سه‌بعدی حول محور Y).
class _FlipPage extends StatelessWidget {
  const _FlipPage({
    required this.controller,
    required this.index,
    required this.imageUrl,
  });

  final PageController controller;
  final int index;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        double delta = 0;
        if (controller.position.hasContentDimensions) {
          delta = (controller.page ?? controller.initialPage.toDouble()) - index;
        }
        final clamped = delta.clamp(-1.0, 1.0);
        final angle = clamped * (math.pi / 2.6);
        final scale = 1 - (clamped.abs() * 0.08);
        return Transform(
          alignment: clamped > 0 ? Alignment.centerLeft : Alignment.centerRight,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0014)
            ..rotateY(angle)
            ..scale(scale),
          child: child,
        );
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 34),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            color: Colors.white,
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 3,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.contain,
                placeholder: (_, __) =>
                    const Center(child: CircularProgressIndicator()),
                errorWidget: (_, __, ___) => const Center(
                  child: Text('بارگذاری صفحه ناموفق بود.'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
