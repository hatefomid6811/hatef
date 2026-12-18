// ============================================================================
// فایل: hatef_mobile/lib/modules/announcements/announcements_screen.dart
// صفحهٔ «اعلانات و اخبار»: عنوان صفحه، پنج تب راست‌به‌چپ، کارت‌های قالب‌دار،
// تاریخ شمسی، نوار «فوری اورژانسی»، پاپ‌آپ جزئیات، رسید خواندن و بنر پایین.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../services/announcement_offline_service.dart';
import '../../services/api_client.dart';
import '../../utils/app_ui_standards.dart';
import '../../widgets/overlay_popup_manager.dart';
import '../../widgets/shell_router.dart';
import '../../widgets/subpage_layout.dart';
import 'announcement_chalkboard_dialog.dart';

/// برچسب‌های دسته‌بندی مطابق فیلد `category_tag` سرور.
const Map<String, String> kAnnouncementCategoryTags = <String, String>{
  'all': 'همه',
  'educational': 'اخبار مدرسه',
  'administrative': 'اطلاعیه عمومی',
  'financial': 'اطلاعیه اختصاصی',
  'extracurricular': 'رویدادهای آموزشی',
};

/// رنگ و آیکون هر دسته؛ برای چیپ دسته روی کارت‌ها.
const Map<String, IconData> _kCategoryIcons = <String, IconData>{
  'educational': Icons.school_outlined,
  'administrative': Icons.campaign_outlined,
  'financial': Icons.receipt_long_outlined,
  'extracurricular': Icons.event_available_outlined,
};

/// آیتم‌های نمونهٔ هر تب.
///
/// این آیتم‌ها فقط زمانی نمایش داده می‌شوند که سرور برای آن دسته هیچ اطلاعیه‌ای
/// نداشته باشد؛ هدف، نمایش قالب و ساختار کارت به مستأجر تازه است. با ثبت اولین
/// اطلاعیهٔ واقعی در همان دسته، نمونه‌ها خودکار کنار می‌روند.
const Map<String, List<Map<String, String>>> _kSampleItems =
    <String, List<Map<String, String>>>{
  'educational': <Map<String, String>>[
    <String, String>{
      'title': 'آغاز ثبت‌نام کلاس‌های تقویتی ترم دوم',
      'body':
          'ثبت‌نام از ۲۵ آذر تا ۵ دی در دفتر مدرسه انجام می‌شود. ظرفیت هر کلاس محدود است.',
      'date': '1405/09/20',
    },
    <String, String>{
      'title': 'برنامهٔ آزمون‌های میان‌ترم',
      'body':
          'جدول کامل آزمون‌ها روی تابلوی اعلانات مدرسه نصب شد و در همین صفحه نیز منتشر می‌شود.',
      'date': '1405/09/14',
    },
  ],
  'administrative': <Map<String, String>>[
    <String, String>{
      'title': 'تغییر ساعت شروع کلاس‌ها در هفتهٔ آینده',
      'body':
          'از شنبهٔ هفتهٔ آینده ساعت شروع کلاس‌ها ۷:۳۰ خواهد بود. لطفاً برنامهٔ سرویس را هماهنگ کنید.',
      'date': '1405/09/18',
    },
    <String, String>{
      'title': 'جلسهٔ عمومی اولیا و مربیان',
      'body':
          'جلسهٔ اولیا روز پنجشنبه ساعت ۱۶ در سالن اجتماعات برگزار می‌شود؛ حضور اولیا ضروری است.',
      'date': '1405/09/11',
    },
  ],
  'financial': <Map<String, String>>[
    <String, String>{
      'title': 'مهلت پرداخت شهریهٔ ترم جاری',
      'body':
          'مهلت پرداخت تا پایان آذر ماه است. امکان پرداخت اقساطی از طریق پنل اولیا فراهم شده است.',
      'date': '1405/09/16',
    },
  ],
  'extracurricular': <Map<String, String>>[
    <String, String>{
      'title': 'اردوی علمی بازدید از پژوهشگاه',
      'body':
          'اردوی پایه‌های هشتم و نهم روز سه‌شنبه برگزار می‌شود. رضایت‌نامهٔ اولیا الزامی است.',
      'date': '1405/09/19',
    },
    <String, String>{
      'title': 'کارگاه رباتیک — ثبت‌نام آزاد',
      'body':
          'کارگاه رباتیک روزهای دوشنبه ساعت ۱۴ در آزمایشگاه برگزار می‌شود؛ ثبت‌نام آزاد است.',
      'date': '1405/09/08',
    },
  ],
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

  /// آیتم نمونهٔ محلی (بدون رکورد سرور) برای نمایش قالب.
  final bool isSample;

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
    this.isSample = false,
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

  /// آیتم نمونهٔ محلی برای یک دسته.
  factory AnnouncementItem.sample(String tag, Map<String, String> raw) {
    return AnnouncementItem(
      id: 0,
      title: raw['title'] ?? '',
      body: raw['body'] ?? '',
      kind: 'news',
      categoryTag: tag,
      isPinned: false,
      publishedAt: raw['date'],
      isSample: true,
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

/// تبدیل ارقام لاتین تاریخ به ارقام فارسی.
String faDigits(String input) {
  const List<String> latin = <String>[
    '0',
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
  ];
  const List<String> persian = <String>[
    '۰',
    '۱',
    '۲',
    '۳',
    '۴',
    '۵',
    '۶',
    '۷',
    '۸',
    '۹',
  ];
  String out = input;
  for (int i = 0; i < latin.length; i++) {
    out = out.replaceAll(latin[i], persian[i]);
  }
  return out;
}

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key, required this.apiClient});

  final ApiClient apiClient;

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
      final String tenantId = ApiClient.tenantId;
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

  /// آیتم‌های واقعی یک دسته؛ اگر خالی بود، نمونه‌های همان دسته.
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

    if (sorted.isNotEmpty) return sorted;

    if (tag == 'all') {
      return _kSampleItems.entries
          .expand((MapEntry<String, List<Map<String, String>>> entry) => entry
              .value
              .map((Map<String, String> raw) =>
                  AnnouncementItem.sample(entry.key, raw)))
          .toList();
    }

    final List<Map<String, String>>? samples = _kSampleItems[tag];
    if (samples == null) return <AnnouncementItem>[];
    return samples
        .map((Map<String, String> raw) => AnnouncementItem.sample(tag, raw))
        .toList();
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

  Future<void> _showDetailPopup(AnnouncementItem item, {String tabTag = 'all'}) async {
    if (item.isEmergency && !item.isRead && !item.isSample) {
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
    final String message = <String>[
      if (item.publishedAtShamsi.isNotEmpty)
        'تاریخ انتشار: ${faDigits(item.publishedAtShamsi)}',
      if (item.body.trim().isNotEmpty) item.body.trim(),
      if (item.isSample)
        'این یک نمونهٔ نمایشی است؛ با ثبت اولین اطلاعیهٔ واقعی در این دسته، جای آن را می‌گیرد.',
    ].join('\n\n');
    final String? frame = announcementFrameForTab(tabTag);
    if (frame != null) {
      await showDialog<void>(
        context: context,
        builder: (_) => AnnouncementChalkboardDialog(
          frame: frame,
          categoryTitle: kAnnouncementCategoryTags[tabTag]!,
          title: item.title,
          message: message,
        ),
      );
      return;
    }
    await OverlayPopupManager.showManagerAlertPopup(
      context: context,
      title: item.title,
      message: message,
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

  Color _colorForCategory(String tag) {
    switch (tag) {
      case 'educational': return const Color(0xFF6C5CE7);
      case 'financial': return const Color(0xFFFF8A3D);
      case 'extracurricular': return const Color(0xFFE84393);
      case 'administrative': return const Color(0xFF00B894);
      default: return const Color(0xFF0984E3);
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

  /// عنوان صفحه؛ چون داخل پوسته هدر مدرسه نمایش داده می‌شود، این نوار
  /// عنوانِ خودِ صفحه است و دکمهٔ بازگشت ندارد.
  Widget _buildPageTitle(ThemeData theme) {
    final ColorScheme colors = theme.colorScheme;
    final int total = _announcements.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppUiStandards.pageHorizontalPadding,
        AppUiStandards.space12,
        AppUiStandards.pageHorizontalPadding,
        AppUiStandards.space8,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 4,
            height: 24,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: AppUiStandards.space8),
          Expanded(
            child: Text(
              'اعلانات و اخبار',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: colors.onSurface,
              ),
            ),
          ),
          if (total > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colors.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${faDigits(total.toString())} مورد',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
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
        AppUiStandards.space8,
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
                      fontWeight: FontWeight.w800,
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

  /// کارت یک اطلاعیه، هم‌قالب با طرح تأییدشده.
  Widget _buildCard(AnnouncementItem item, ThemeData theme, String tabTag) {
    final ColorScheme colors = theme.colorScheme;
    final Color accent = item.isEmergency ? colors.error : _colorForCategory(item.categoryTag);
    final String categoryLabel =
        kAnnouncementCategoryTags[item.categoryTag] ?? 'اطلاعیه';

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppUiStandards.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppUiStandards.cardRadius),
        onTap: () => _showDetailPopup(item, tabTag: tabTag),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
              colors: <Color>[accent.withOpacity(0.10), colors.surface],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: accent.withOpacity(0.25),
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // نوار رنگی سمت راست کارت.
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: const BorderRadiusDirectional.only(
                      topEnd: Radius.circular(AppUiStandards.cardRadius),
                      bottomEnd: Radius.circular(AppUiStandards.cardRadius),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppUiStandards.space12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            // چیپ دسته.
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    _kCategoryIcons[item.categoryTag] ??
                                        _iconForKind(item.kind),
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    categoryLabel,
                                    style: theme.textTheme.labelSmall
                                        ?.copyWith(
                                      color: Colors.white,
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (item.isSample) ...<Widget>[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'نمونه',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                            const Spacer(),
                            if (item.isPinned)
                              const Icon(
                                Icons.push_pin,
                                size: 16,
                                color: Colors.amber,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppUiStandards.space8),
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontFamily: 'Vazirmatn',
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            height: 1.5,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppUiStandards.space4),
                        Text(
                          item.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            color: colors.onSurfaceVariant,
                            height: 1.7,
                          ),
                        ),
                        const SizedBox(height: AppUiStandards.space8),
                        Row(
                          children: <Widget>[
                            if (item.publishedAtShamsi.isNotEmpty) ...<Widget>[
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 13,
                                color: colors.outline,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                faDigits(item.publishedAtShamsi),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.outline,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const Spacer(),
                            if (item.readCount > 0) ...<Widget>[
                              Icon(
                                Icons.visibility_outlined,
                                size: 13,
                                color: colors.outline,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                faDigits(item.readCount.toString()),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.outline,
                                ),
                              ),
                              const SizedBox(width: AppUiStandards.space8),
                            ],
                            Text(
                              'مشاهده',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_left_rounded,
                              size: 16,
                              color: colors.primary,
                            ),
                          ],
                        ),
                      ],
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
          AppUiStandards.space8,
          AppUiStandards.pageHorizontalPadding,
          AppUiStandards.space16,
        ),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        itemCount: items.length,
        separatorBuilder: (_, __) =>
            const SizedBox(height: AppUiStandards.space12),
        itemBuilder: (BuildContext context, int index) =>
            _buildCard(items[index], theme, tag),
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
    final ThemeData theme = Theme.of(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SubpageLayout(
        title: 'اعلانات و اخبار',
        useAnnouncementsTabArtwork: true,
        showAppBar: !insideShell,
        showBackButton: false,
        header: insideShell ? _buildPageTitle(theme) : null,
        showBottomBanner: !insideShell,
        bottomBannerSlot: 'rectangle_2',
        initialTabIndex: _selectedTabIndex,
        paletteOffset: 0,
        onTabChanged: (int index) {
          setState(() => _selectedTabIndex = index);
        },
        tabs: _tabTags
            .map(
              (String tag) => SubpageTab(
                title: kAnnouncementCategoryTags[tag] ?? tag,
                icon: tag == 'all'
                    ? Icons.grid_view_rounded
                    : (_kCategoryIcons[tag] ?? Icons.campaign_outlined),
                child: _buildTabContent(tag),
              ),
            )
            .toList(),
      ),
    );
  }
}
