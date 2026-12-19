import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/api_client.dart';
import 'publication_scope.dart';

/// صفحهٔ «نشریه دیجیتال».
///
/// ساختار مطابق طرح:
/// ۱) ردیف بالا: دایرهٔ آرشیو (جایگاه بنر `circle_1`) + کارت عنوان و عوامل تهیه.
/// ۲) فریم کتابچه با ورق‌زدن انیمیشنی و فلش‌های چپ/راست.
/// ۳) دکمه‌های «ذخیره» و «فهرست مطالب» زیر فریم.
/// تا زمانی که مدیر/مستأجر تصویر صفحات را بارگذاری نکند، تصویر پیش‌فرض
/// کتابچه نمایش داده می‌شود و با رسیدن تصاویر واقعی خودکار جایگزین می‌شود.
class DigitalMagazineScreen extends StatefulWidget {
  const DigitalMagazineScreen({super.key}) : _scope = PublicationScope.publicMedia;
  const DigitalMagazineScreen.basij({super.key}) : _scope = PublicationScope.basij;
  const DigitalMagazineScreen.anjoman({super.key}) : _scope = PublicationScope.anjoman;

  final PublicationScope _scope;

  @override
  State<DigitalMagazineScreen> createState() => _DigitalMagazineScreenState();
}

class _DigitalMagazineScreenState extends State<DigitalMagazineScreen> {
  static const String _placeholderAsset = 'assets/images/magazine_placeholder.webp';

  bool _isLoading = true;
  String? _errorMessage;
  List<DigitalMagazineIssue> _issues = [];

  DigitalMagazineIssue? _selectedIssue;
  int _currentPageIndex = 0;
  final PageController _pageController = PageController();

  // جایگاه دایرهٔ آرشیو
  List<dynamic> _archiveSlides = [];
  int _archiveViewCount = 0;

  // ذخیره‌ها: کلید = "<issueId>:<pageIndex>"
  final Set<String> _bookmarks = <String>{};

  String get _magazinesPath => '${widget._scope.apiPrefix}/magazines/';

  String get _bookmarkKey => widget._scope.isDedicated
      ? '${widget._scope.slug}_magazine_bookmarks'
      : 'magazine_bookmarks';

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
    _fetchMagazines();
    _fetchArchiveBanner();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------
  // داده‌ها
  // ------------------------------------------------------------------
  Future<void> _fetchMagazines() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiClient.get(_magazinesPath, auth: true);
      if (!mounted) return;

      List dataList = [];
      if (response is List) {
        dataList = response;
      } else if (response is Map && response['results'] is List) {
        dataList = response['results'];
      }

      final issues = dataList.map((item) {
        final rawPages = item['pages'] ?? item['image_pages'];
        final List<String> pagesList = [];
        if (rawPages is List) {
          for (final p in rawPages) {
            String url = '';
            if (p is Map) {
              url = (p['image_url'] ?? p['image'] ?? p['url'] ?? '').toString();
            } else {
              url = p.toString();
            }
            if (url.trim().isNotEmpty) pagesList.add(_resolveUrl(url.trim()));
          }
        }
        return DigitalMagazineIssue(
          id: item['id']?.toString() ?? '1',
          title: item['title']?.toString() ?? 'نشریه دیجیتال',
          issueNumber: item['issue_no']?.toString(),
          coverUrl: item['cover']?.toString(),
          editorialStaff: item['editorial_staff']?.toString(),
          pages: pagesList,
        );
      }).toList();

      // لیست نشریات تصاویر صفحات را برنمی‌گرداند؛ هر نشریه‌ای که صفحاتش
      // در پاسخ نبود از اکشن اختصاصی /magazines/<id>/pages/ گرفته می‌شود.
      for (final issue in issues) {
        if (issue.pages.isNotEmpty) continue;
        try {
          final pagesResp = await ApiClient.get(
            '$_magazinesPath${issue.id}/pages/',
            auth: true,
          );
          if (!mounted) return;
          List pageItems = [];
          if (pagesResp is List) {
            pageItems = pagesResp;
          } else if (pagesResp is Map && pagesResp['results'] is List) {
            pageItems = pagesResp['results'];
          }
          final List<String> loaded = [];
          for (final p in pageItems) {
            String url = '';
            if (p is Map) {
              url = (p['image_url'] ?? p['image'] ?? p['url'] ?? '').toString();
            } else {
              url = p.toString();
            }
            if (url.trim().isNotEmpty) loaded.add(_resolveUrl(url.trim()));
          }
          if (loaded.isNotEmpty) {
            issue.pages.addAll(loaded);
          }
        } catch (_) {
          // اگر صفحات در دسترس نبود، همان تصویر پیش‌فرض نمایش داده می‌شود.
        }
      }

      setState(() {
        _issues = issues;
        _selectedIssue = issues.isNotEmpty ? issues.first : null;
        _currentPageIndex = 0;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'خطا در دریافت نشریات. لطفاً مجدداً تلاش کنید.';
      });
    }
  }

  static String _resolveUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final base = ApiClient.baseUrl;
    if (url.startsWith('/')) return '$base$url';
    return '$base/$url';
  }

  Future<void> _fetchArchiveBanner() async {
    try {
      final data = await ApiClient.get(
        widget._scope.isDedicated
            ? '${widget._scope.apiPrefix}/archive-banners/grouped/'
            : '/api/v1/banners/grouped/',
        auth: widget._scope.isDedicated,
      );
      if (!mounted || data is! Map) return;
      final key = widget._scope.isDedicated
          ? '${widget._scope.slug}_magazine_circle_1'
          : 'circle_1';
      final slides = data[key];
      if (slides is List && slides.isNotEmpty) {
        int count = 0;
        final first = slides.first;
        if (first is Map) {
          final raw = first['view_count'];
          count = raw is int ? raw : int.tryParse('${raw ?? ''}') ?? 0;
        }
        setState(() {
          _archiveSlides = slides;
          _archiveViewCount = count;
        });
      }
    } catch (_) {
      // دایرهٔ آرشیو با تصویر پیش‌فرض نمایش داده می‌شود.
    }
  }

  Future<void> _loadBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_bookmarkKey) ?? <String>[];
      if (!mounted) return;
      setState(() => _bookmarks.addAll(saved));
    } catch (_) {}
  }

  Future<void> _toggleBookmark() async {
    final issue = _selectedIssue;
    if (issue == null) return;
    final key = '${issue.id}:$_currentPageIndex';
    setState(() {
      if (!_bookmarks.remove(key)) _bookmarks.add(key);
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_bookmarkKey, _bookmarks.toList());
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_bookmarks.contains(key) ? 'این صفحه ذخیره شد' : 'ذخیره برداشته شد'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // ------------------------------------------------------------------
  // ورق‌زدن
  // ------------------------------------------------------------------
  void _goToPage(int index) {
    final issue = _selectedIssue;
    if (issue == null || issue.pages.isEmpty) return;
    if (index < 0 || index >= issue.pages.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeInOutCubic,
    );
  }

  // ------------------------------------------------------------------
  // شیت‌ها
  // ------------------------------------------------------------------
  void _openArchive() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(maxHeight: 400),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'آرشیو نشریات پیشین',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: _issues.isEmpty
                  ? const Center(child: Text('آرشیوی موجود نیست'))
                  : ListView.builder(
                      itemCount: _issues.length,
                      itemBuilder: (context, index) {
                        final issue = _issues[index];
                        return ListTile(
                          leading: const Icon(Icons.menu_book_outlined, color: Color(0xFF2F6FED)),
                          title: Text(issue.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: issue.issueNumber != null
                              ? Text('شماره ${issue.issueNumber}')
                              : null,
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () {
                            Navigator.pop(ctx);
                            setState(() {
                              _selectedIssue = issue;
                              _currentPageIndex = 0;
                            });
                            if (_pageController.hasClients) _pageController.jumpToPage(0);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openTableOfContents(DigitalMagazineIssue issue) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(maxHeight: 350),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'فهرست مطالب',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Divider(),
            Expanded(
              child: issue.pages.isEmpty
                  ? const Center(child: Text('هنوز صفحه‌ای برای این نشریه بارگذاری نشده است'))
                  : ListView.builder(
                      itemCount: issue.pages.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF2F6FED).withOpacity(0.1),
                            child: Text('${index + 1}',
                                style: const TextStyle(color: Color(0xFF2F6FED))),
                          ),
                          title: Text('صفحه ${index + 1}'),
                          onTap: () {
                            Navigator.pop(ctx);
                            _goToPage(index);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // ردیف بالا: دایرهٔ آرشیو + کارت عنوان و عوامل تهیه
  // ------------------------------------------------------------------
  Widget _archiveCircle() {
    String? imageUrl;
    if (_archiveSlides.isNotEmpty && _archiveSlides.first is Map) {
      final first = _archiveSlides.first as Map;
      final raw = (first['image_url'] ?? first['image'] ?? '').toString().trim();
      if (raw.isNotEmpty) imageUrl = raw;
    }
    return GestureDetector(
      onTap: _openArchive,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFE8EEF9),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.10),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl == null
                ? const Icon(Icons.photo_library_outlined, color: Color(0xFF2F6FED), size: 36)
                : CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => const Center(
                      child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                    errorWidget: (_, __, ___) =>
                        const Icon(Icons.photo_library_outlined, color: Color(0xFF2F6FED), size: 36),
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            '$_archiveViewCount شماره',
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _infoCard() {
    final issue = _selectedIssue;
    final title = issue?.title ?? 'نشریه دیجیتال';
    final staff = (issue?.editorialStaff ?? '').trim().isNotEmpty
        ? issue!.editorialStaff!.trim()
        : (widget._scope.isDedicated
            ? 'عوامل تهیه و تنظیم: ${widget._scope.label}'
            : 'عوامل تهیه و تنظیم: واحد رسانه مدرسه');
    final issueNo = issue?.issueNumber;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, size: 20, color: Color(0xFF2F6FED)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              if (issueNo != null && issueNo.trim().isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2F6FED).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'شماره $issueNo',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF2F6FED), fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.edit_note_rounded, size: 18, color: Color(0xFF64748B)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  staff,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _topRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _archiveCircle(),
            const SizedBox(width: 10),
            Expanded(child: _infoCard()),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // فریم کتابچه
  // ------------------------------------------------------------------
  Widget _pageImage(String? url) {
    if (url == null || url.trim().isEmpty) {
      return Image.asset(_placeholderAsset, fit: BoxFit.contain);
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.contain,
      placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
      errorWidget: (_, __, ___) => Image.asset(_placeholderAsset, fit: BoxFit.contain),
    );
  }

  Widget _reader(DigitalMagazineIssue issue) {
    final bool hasPages = issue.pages.isNotEmpty;
    final int pageCount = hasPages ? issue.pages.length : 1;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 44),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.10),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView.builder(
                          controller: _pageController,
                          itemCount: pageCount,
                          onPageChanged: (i) => setState(() => _currentPageIndex = i),
                          itemBuilder: (context, index) {
                            return _pageImage(hasPages ? issue.pages[index] : null);
                          },
                        ),
                        if (pageCount > 0)
                          Positioned(
                            bottom: 12,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E3A5F).withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'صفحه ${_currentPageIndex + 1} از $pageCount',
                                  style: const TextStyle(color: Colors.white, fontSize: 12),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (pageCount > 0) ...[
                  Positioned(
                    left: 4,
                    child: _arrowButton(
                      icon: Icons.chevron_right,
                      enabled: _currentPageIndex > 0,
                      onTap: () => _goToPage(_currentPageIndex - 1),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    child: _arrowButton(
                      icon: Icons.chevron_left,
                      enabled: _currentPageIndex < issue.pages.length - 1,
                      onTap: () => _goToPage(_currentPageIndex + 1),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        // نقطه‌های نشانگر صفحه
        if (pageCount > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(pageCount, (index) {
                final bool active = _currentPageIndex == index;
                return GestureDetector(
                  onTap: () => _goToPage(index),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 18 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFF2F6FED) : const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ),
        // دکمه‌های ذخیره (چپ) و فهرست مطالب (راست)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: _actionButton(
                  icon: _bookmarks.contains('${issue.id}:$_currentPageIndex')
                      ? Icons.bookmark
                      : Icons.bookmark_border,
                  label: 'ذخیره',
                  active: _bookmarks.contains('${issue.id}:$_currentPageIndex'),
                  onTap: _toggleBookmark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _actionButton(
                  icon: Icons.format_list_bulleted,
                  label: 'فهرست مطالب',
                  onTap: () => _openTableOfContents(issue),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _arrowButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(enabled ? 0.14 : 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 24,
          color: enabled ? const Color(0xFF1E3A5F) : const Color(0xFFCBD5E1),
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: active ? const Color(0xFF2F6FED) : const Color(0xFF1E3A5F)),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: active ? const Color(0xFF2F6FED) : const Color(0xFF1E3A5F),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // بدنه
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final errorMessage = _errorMessage;
    if (errorMessage != null && !widget._scope.isDedicated) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(errorMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _fetchMagazines, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }

    // وقتی نشریه‌ای از سرور نیامده هم قاب کتابچه با فلش‌های ورق‌زدن،
    // شماره صفحه، نشانک و فهرست مطالب نمایش داده می‌شود (با یک صفحهٔ پیش‌فرض).
    final issue = _selectedIssue ??
        const DigitalMagazineIssue(
          id: 'placeholder',
          title: 'نشریه دیجیتال',
          pages: <String>[],
        );
    return Column(
      children: [
        _topRow(),
        if (errorMessage != null)
          TextButton(
            onPressed: _fetchMagazines,
            child: Text(
              'دریافت نشریات ${widget._scope.label} انجام نشد. تلاش مجدد',
              textAlign: TextAlign.center,
            ),
          ),
        Expanded(child: _reader(issue)),
      ],
    );
  }
}

class DigitalMagazineIssue {
  const DigitalMagazineIssue({
    required this.id,
    required this.title,
    this.issueNumber,
    this.coverUrl,
    this.editorialStaff,
    required this.pages,
  });

  final String id;
  final String title;
  final String? issueNumber;
  final String? coverUrl;
  final String? editorialStaff;
  final List<String> pages;
}
