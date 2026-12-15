import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../services/banner_service.dart';
import '../../widgets/banner_slot_widget.dart';
import '../../widgets/shell_router.dart';

/// صفحهٔ «روزنامهٔ دیواری».
///
/// چیدمان راست‌به‌چپ:
/// ۱) ردیف بالا: دایرهٔ آرشیو (circle_1) + دو مستطیل بنر (rectangle_1/2).
/// ۲) کادر اطلاعات: عنوان، عوامل تهیه، شمارهٔ انتشار.
/// ۳) کادر پایین: صفحهٔ روزنامه که مدیر بارگذاری می‌کند؛ تا پیش از
///    بارگذاری، قاب پیش‌فرض طرح‌دار نمایش داده می‌شود و به‌محض دریافت
///    تصویر از API خودکار جایگزین می‌شود.
class WallNewspaperScreen extends StatefulWidget {
  const WallNewspaperScreen({super.key});

  @override
  State<WallNewspaperScreen> createState() => _WallNewspaperScreenState();
}

class _WallNewspaperScreenState extends State<WallNewspaperScreen> {
  final BannerService _bannerService = BannerService(ApiClient());

  bool _isLoading = true;
  bool _loadingBanners = true;
  String? _error;
  List<Map<String, dynamic>> _items = const <Map<String, dynamic>>[];
  Map<String, dynamic> _banners = <String, dynamic>{};
  bool _showArchive = false;

  @override
  void initState() {
    super.initState();
    _load();
    _loadBanners();
  }

  Future<void> _loadBanners() async {
    try {
      final Map<String, dynamic> data = await _bannerService.groupedBanners();
      if (!mounted) return;
      setState(() {
        _banners = data;
        _loadingBanners = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingBanners = false);
    }
  }

  List<dynamic> _slot(String key) {
    final dynamic value = _banners[key];
    return value is List ? value : const <dynamic>[];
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
            'title': (item['title'] ?? '').toString(),
            'issue_no': item['issue_no'],
            'cover': (item['cover'] ?? '').toString(),
            'staff': (item['editorial_staff'] ?? '').toString(),
            'published_at': (item['published_at'] ?? '').toString(),
            'views': item['views'] ?? item['view_count'],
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

  Future<void> _refresh() async {
    await Future.wait(<Future<void>>[_load(), _loadBanners()]);
  }

  Map<String, dynamic>? get _current => _items.isEmpty ? null : _items.first;

  String _viewsText(Object? raw) {
    final int value = raw is num ? raw.toInt() : int.tryParse('$raw') ?? 0;
    if (value >= 1000) {
      final double k = value / 1000;
      return '${k.toStringAsFixed(k >= 10 ? 0 : 1)}K';
    }
    return '$value';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: ShellRouter.subpageAppBar(context, 'روزنامه دیواری'),
      backgroundColor: ShellRouter.pageBackground(context, theme),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
          children: <Widget>[
            _topRow(theme),
            const SizedBox(height: 14),
            _infoCard(theme),
            const SizedBox(height: 12),
            _newspaperPage(theme),
            if (_showArchive) ...<Widget>[
              const SizedBox(height: 16),
              _archiveHeader(theme),
              const SizedBox(height: 8),
              if (_items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Text(
                      'آرشیو خالی است.',
                      style: TextStyle(fontSize: 12, color: theme.hintColor),
                    ),
                  ),
                )
              else
                ..._items.map(
                  (Map<String, dynamic> item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ArchiveRow(
                      item: item,
                      views: _viewsText(item['views']),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _topRow(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _archiveCircle(theme),
        const SizedBox(width: 10),
        Expanded(child: _bannerBox('rectangle_1', 0)),
        const SizedBox(width: 10),
        Expanded(child: _bannerBox('rectangle_2', 1)),
      ],
    );
  }

  Widget _archiveCircle(ThemeData theme) {
    final List<dynamic> slides = _slot('circle_1');
    final int count = _items.length;
    return GestureDetector(
      onTap: () => setState(() => _showArchive = !_showArchive),
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: <Widget>[
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: <Color>[Color(0xFF2E5C9A), Color(0xFF1F3A63)],
              ),
              border: Border.all(
                color: _showArchive
                    ? const Color(0xFF4C8DFF)
                    : const Color(0xFFE2E8F0),
                width: _showArchive ? 3 : 2,
              ),
            ),
            child: ClipOval(
              child: slides.isNotEmpty && !_loadingBanners
                  ? BannerSlotWidget(slot: 'circle_1', slides: slides)
                  : const Center(
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 34,
                        color: Colors.white70,
                      ),
                    ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                '$count شماره',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F3A63),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerBox(String slot, int index) {
    final List<dynamic> slides = _slot(slot);
    final List<Color> fallback = index == 0
        ? const <Color>[Color(0xFF1E5AA8), Color(0xFF2E7BD6)]
        : const <Color>[Color(0xFFE8A317), Color(0xFFF2C14E)];
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 96,
        child: slides.isNotEmpty && !_loadingBanners
            ? BannerSlotWidget(slot: slot, slides: slides)
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: fallback,
                  ),
                ),
                child: Stack(
                  children: <Widget>[
                    Center(
                      child: Icon(
                        index == 0
                            ? Icons.science_outlined
                            : Icons.school_outlined,
                        size: 38,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              Icons.visibility_outlined,
                              size: 11,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _viewsText(_current?['views']),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _infoCard(ThemeData theme) {
    final Map<String, dynamic>? item = _current;
    final String title =
        (item?['title'] as String?)?.trim().isNotEmpty == true
            ? (item!['title'] as String).trim()
            : 'روزنامه دیواری';
    final String staff = (item?['staff'] as String?)?.trim() ?? '';
    final String issue =
        item?['issue_no'] == null ? '' : 'شمارهٔ ${item!['issue_no']}';
    final String published = (item?['published_at'] as String?)?.trim() ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F3A63),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(
                Icons.groups_outlined,
                size: 14,
                color: Color(0xFF9AAABF),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  staff.isEmpty
                      ? 'عوامل تهیه: شورای دانش‌آموزی واحد رسانه'
                      : 'عوامل تهیه: $staff',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6B7F99),
                  ),
                ),
              ),
            ],
          ),
          if (issue.isNotEmpty || published.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                const Icon(
                  Icons.event_note_outlined,
                  size: 14,
                  color: Color(0xFF9AAABF),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    <String>[issue, published]
                        .where((String s) => s.isNotEmpty)
                        .join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6B7F99),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _newspaperPage(ThemeData theme) {
    final String cover = (_current?['cover'] as String?)?.trim() ?? '';
    if (cover.isEmpty) {
      return _defaultPage();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: CachedNetworkImage(
        imageUrl: cover,
        fit: BoxFit.fitWidth,
        width: double.infinity,
        placeholder: (_, __) => const AspectRatio(
          aspectRatio: 3 / 4,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (_, __, ___) => _defaultPage(),
      ),
    );
  }

  Widget _defaultPage() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD8C9A6), width: 2),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFFFFDF6), Color(0xFFF7F1E3)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Text(
            'روزنامه دیواری',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF5B3E8E),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF3E9D2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD8C9A6)),
              ),
              child: const Text(
                'دبیرستان دوره اول',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7A5C2E),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _sectionBox('اخبار مدرسه', const Color(0xFF7B4FA8)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _sectionBox('قلم دانش‌آموزان', const Color(0xFF6B8E23)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _sectionBox('علوم و فناوری', const Color(0xFF6B8E23)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _sectionBox('هنر و فرهنگ', const Color(0xFFD46A8C)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _sectionBox('تقویم مناسبت‌ها', const Color(0xFF7B4FA8), lines: 3),
          const SizedBox(height: 10),
          Center(
            child: Text(
              'هنوز صفحه‌ای توسط مدیر بارگذاری نشده است.',
              style: TextStyle(fontSize: 10.5, color: Colors.brown.shade300),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionBox(String title, Color color, {int lines = 4}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 14.0 * lines,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE7DCC4)),
          ),
        ),
      ],
    );
  }

  Widget _archiveHeader(ThemeData theme) {
    return Row(
      children: <Widget>[
        const Expanded(
          child: Text(
            'آرشیو روزنامه‌ها',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F3A63),
            ),
          ),
        ),
        GestureDetector(
          onTap: () => setState(() => _showArchive = false),
          child: Text(
            'بستن',
            style: TextStyle(fontSize: 11, color: theme.hintColor),
          ),
        ),
      ],
    );
  }
}

class _ArchiveRow extends StatelessWidget {
  const _ArchiveRow({required this.item, required this.views});

  final Map<String, dynamic> item;
  final String views;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String cover = (item['cover'] ?? '').toString();
    final String title = (item['title'] ?? '').toString();
    final String staff = (item['staff'] ?? '').toString();
    final String issue =
        item['issue_no'] == null ? '' : 'شمارهٔ ${item['issue_no']}';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 56,
              height: 56,
              child: cover.isEmpty
                  ? Container(
                      color: const Color(0xFFEDF1F7),
                      child: const Icon(
                        Icons.article_outlined,
                        size: 22,
                        color: Color(0xFF9AAABF),
                      ),
                    )
                  : CachedNetworkImage(imageUrl: cover, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title.isEmpty ? 'روزنامه دیواری' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F3A63),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  <String>[issue, staff.isEmpty ? '' : 'عوامل: $staff']
                      .where((String s) => s.isNotEmpty)
                      .join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: theme.hintColor),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: <Widget>[
              const Icon(
                Icons.visibility_outlined,
                size: 12,
                color: Color(0xFF9AAABF),
              ),
              const SizedBox(width: 3),
              Text(
                views,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6B7F99),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
