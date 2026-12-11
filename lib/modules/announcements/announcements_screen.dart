// ============================================================================
// فایل: hatef_mobile/lib/modules/announcements/announcements_screen.dart
// صفحهٔ «اعلانات و اخبار» با پنج تب، تاریخ شمسی، پاپ‌آپ جزئیات و بنر پایین.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../services/announcement_offline_service.dart';
import '../../services/api_client.dart';
import '../../utils/app_ui_standards.dart';
import '../../widgets/overlay_popup_manager.dart';
import '../../widgets/shell_router.dart';
import '../../widgets/subpage_layout.dart';

/// برچسب‌های دسته‌بندی مطابق فیلد `category_tag` سرور.
const Map<String, String> kAnnouncementCategoryTags = <String, String>{
  'all': 'همه',
  'educational': 'اخبار مدرسه',
  'administrative': 'اطلاعیه عمومی',
  'financial': 'اطلاعیه اختصاصی',
  'extracurricular': 'رویدادهای آموزشی',
};

class AnnouncementItem {
  final int id;
  final String title;
  final String body;
  final String kind;
  final String categoryTag;
  final bool isPinned;
  final bool isEmergency;
  final bool isRead;
  final int readCount;
  final String? publishedAt;

  AnnouncementItem({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.isPinned,
    this.categoryTag = 'administrative',
    this.isEmergency = false,
    this.isRead = false,
    this.readCount = 0,
    this.publishedAt,
  });

  factory AnnouncementItem.fromJson(Map<String, dynamic> json) {
    final int readCount = json['read_count'] is int
        ? json['read_count'] as int
        : int.tryParse(json['read_count']?.toString() ?? '') ?? 0;
    final String kind = json['kind']?.toString() ?? 'news';
    return AnnouncementItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      kind: kind,
      categoryTag: json['category_tag']?.toString() ?? 'administrative',
      isPinned: json['is_pinned'] == true,
      isEmergency: json['is_emergency'] == true || kind == 'urgent',
      isRead: readCount > 0,
      readCount: readCount,
      publishedAt: json['published_at']?.toString(),
    );
  }

  /// تاریخ شمسی خوانا؛ اگر مقدار سرور کوتاه یا نامعتبر بود، رشتهٔ خام برمی‌گردد.
  String get publishedAtShamsi {
    final String? raw = publishedAt;
    if (raw == null || raw.trim().isEmpty) return '';
    final DateTime? parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      return raw.length > 10 ? raw.substring(0, 10) : raw;
    }
    final Jalali jalali = Jalali.fromDateTime(parsed.toLocal());
    final f = jalali.formatter;
    return '${f.yyyy}/${f.mm}/${f.dd}';
  }
}

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, required this.apiClient});

  final ApiClientInstance apiClient;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  List<AnnouncementItem> _announcements = <AnnouncementItem>[];
  bool _loading = true;
  String? _error;
  int _selectedTabIndex = 0;

  static const List<String> _tabTags = <String>[
    'all',
    'educational',
    'administrative',
    'financial',
    'extracurricular',
  ];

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
      final String tenantId = ApiClient.tenantId ?? 'hatef';
      final List<Map<String, dynamic>> dataList =
          await AnnouncementOfflineService.getAnnouncements(tenantId);

      if (!mounted) return;
      setState(() {
        _announcements = dataList
            .map((Map<String, dynamic> item) => AnnouncementItem.fromJson(item))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در دریافت اطلاعیه‌ها: $e';
        _loading = false;
      });
    }
  }

  List<AnnouncementItem> _itemsForTag(String tag) {
    final List<AnnouncementItem> source = tag == 'all'
        ? _announcements
        : _announcements
            .where((AnnouncementItem item) => item.categoryTag == tag)
            .toList();

    final List<AnnouncementItem> sorted = List<AnnouncementItem>.from(source);
    sorted.sort((AnnouncementItem a, AnnouncementItem b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final String da = a.publishedAt ?? '';
      final String db = b.publishedAt ?? '';
      return db.compareTo(da);
    });
    return sorted;
  }

  Future<void> _sendReadReceipt(AnnouncementItem item) async {
    if (item.id <= 0) return;
    try {
      await ApiClient.post(
        '/api/v1/announcement-read-receipts/',
        <String, dynamic>{'announcement': item.id},
      );
    } catch (_) {
      // ثبت رسید خواندن نباید نمایش جزئیات را متوقف کند.
    }
  }

  Future<void> _showDetailPopup(AnnouncementItem item) async {
    if (item.isEmergency && !item.isRead) {
      await _sendReadReceipt(item);
      if (!mounted) return;
      setState(() {
        _announcements = _announcements
            .map((AnnouncementItem a) => a.id == item.id
                ? AnnouncementItem(
                    id: a.id,
                    title: a.title,
                    body: a.body,
                    kind: a.kind,
                    categoryTag: a.categoryTag,
                    isPinned: a.isPinned,
                    isEmergency: a.isEmergency,
                    isRead: true,
                    readCount: a.readCount + 1,
                    publishedAt: a.publishedAt,
                  )
                : a)
            .toList();
      });
    }

    if (!mounted) return;
    await OverlayPopupManager.showManagerAlertPopup(
      context: context,
      title: item.title,
      message: <String>[
        if (item.publishedAtShamsi.isNotEmpty)
          'تاریخ انتشار: ${item.publishedAtShamsi}',
        if (item.body.trim().isNotEmpty) item.body.trim(),
      ].join('\n\n'),
      confirmButtonText: 'بستن',
    );
  }

  IconData _iconForKind(String kind) {
    switch (kind) {
      case 'urgent':
        return Icons.warning_amber_rounded;
      case 'circular':
        return Icons.description_outlined;
      default:
        return Icons.campaign_outlined;
    }
  }

  Color _colorForKind(String kind, ColorScheme scheme) {
    switch (kind) {
      case 'urgent':
        return scheme.error;
      case 'circular':
        return scheme.primary;
      default:
        return scheme.secondary;
    }
  }

  Widget _buildEmergencyBar(ThemeData theme) {
    final List<AnnouncementItem> urgent = _announcements
        .where((AnnouncementItem item) => item.isEmergency)
        .toList();
    if (urgent.isEmpty) return const SizedBox.shrink();

    final AnnouncementItem latest = urgent.first;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppUiStandards.pageHorizontalPadding,
        AppUiStandards.space12,
        AppUiStandards.pageHorizontalPadding,
        0,
      ),
      child: Material(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AppUiStandards.cardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUiStandards.cardRadius),
          onTap: () => _showDetailPopup(latest),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppUiStandards.space12,
              vertical: AppUiStandards.space12,
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.priority_high_rounded,
                  color: theme.colorScheme.onErrorContainer,
                  size: 20,
                ),
                const SizedBox(width: AppUiStandards.space8),
                Expanded(
                  child: Text(
                    'فوری اورژانسی: ${latest.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(String tag) {
    final ThemeData theme = Theme.of(context);
    final List<AnnouncementItem> items = _itemsForTag(tag);

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppUiStandards.space24),
          child: Text(
            'هیچ اطلاعیه‌ای در این دسته ثبت نشده است.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchAnnouncements,
      child: ListView.separated(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppUiStandards.pageHorizontalPadding,
          AppUiStandards.space12,
          AppUiStandards.pageHorizontalPadding,
          AppUiStandards.space16,
        ),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        itemCount: items.length,
        separatorBuilder: (_, __) =>
            const SizedBox(height: AppUiStandards.space12),
        itemBuilder: (BuildContext context, int index) {
          final AnnouncementItem item = items[index];
          final Color iconColor = _colorForKind(item.kind, theme.colorScheme);

          return Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppUiStandards.cardRadius),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppUiStandards.cardRadius),
              onTap: () => _showDetailPopup(item),
              child: Container(
                padding: const EdgeInsets.all(AppUiStandards.space16),
                decoration: BoxDecoration(
                  borderRadius:
                      BorderRadius.circular(AppUiStandards.cardRadius),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withOpacity(0.6),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: iconColor.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _iconForKind(item.kind),
                        color: iconColor,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: AppUiStandards.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              if (item.isPinned) ...<Widget>[
                                const Icon(
                                  Icons.push_pin,
                                  size: 15,
                                  color: Colors.amber,
                                ),
                                const SizedBox(width: AppUiStandards.space4),
                              ],
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppUiStandards.space4),
                          Text(
                            item.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.6,
                            ),
                          ),
                          if (item.publishedAtShamsi.isNotEmpty) ...<Widget>[
                            const SizedBox(height: AppUiStandards.space8),
                            Text(
                              item.publishedAtShamsi,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabContent(String tag) {
    final ThemeData theme = Theme.of(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppUiStandards.space24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: AppUiStandards.space16),
              FilledButton.icon(
                onPressed: _fetchAnnouncements,
                icon: const Icon(Icons.refresh),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: <Widget>[
        _buildEmergencyBar(theme),
        Expanded(child: _buildList(tag)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool insideShell = ShellRouter.insideShell(context);

    return SubpageLayout(
      title: 'اعلانات و اخبار',
      showAppBar: !insideShell,
      showBottomBanner: !insideShell,
      bottomBannerSlot: 'rectangle_2',
      initialTabIndex: _selectedTabIndex,
      onTabChanged: (int index) {
        setState(() => _selectedTabIndex = index);
      },
      tabs: _tabTags
          .map(
            (String tag) => SubpageTab(
              title: kAnnouncementCategoryTags[tag] ?? tag,
              icon: tag == 'all' ? Icons.apps_rounded : null,
              child: _buildTabContent(tag),
            ),
          )
          .toList(),
    );
  }
}
