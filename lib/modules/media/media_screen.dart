import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../services/tile_skin_store.dart';
import '../../widgets/tile_icon.dart';

import '../../services/api_client.dart';
import '../../services/banner_service.dart';
import '../../widgets/banner_slot_widget.dart';
import '../../widgets/shell_router.dart';
import 'digital_magazine_screen.dart';
import 'gallery_detail_screen.dart';
import 'podcast_screen.dart';
import 'wall_newspaper_screen.dart';

/// صفحهٔ «رسانه و نشریه».
///
/// چیدمان از بالا به پایین (مطابق طرح تأییدشده):
/// سه بنر دایره‌ای ← کاشی گالری + جعبهٔ پیش‌نمایش چرخشی ← سه کاشی
/// (نشریه دیجیتال، پادکست، روزنامه دیواری) ← دو بنر مستطیلی.
/// هدر ثابت، تیکر و نوار پایین از پوستهٔ اصلی می‌آیند.
///
/// همهٔ محتوا از API همان مستأجر خوانده می‌شود؛ هیچ تصویر نمونهٔ ثابتی
/// در کد نیست و پیش‌نمایش گالری هر ۳ ثانیه عوض می‌شود.
class MediaScreen extends StatefulWidget {
  const MediaScreen({super.key});

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  final BannerService _bannerService = BannerService(ApiClient());

  bool _loadingBanners = true;
  Map<String, dynamic> _banners = const <String, dynamic>{};

  List<String> _previewImages = const <String>[];
  int _previewIndex = 0;
  Timer? _previewTimer;

  @override
  void initState() {
    super.initState();
    _loadBanners();
    _loadGalleryPreview();
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadBanners() async {
    final data = await _bannerService.groupedBanners();
    if (!mounted) return;
    setState(() {
      _banners = data;
      _loadingBanners = false;
    });
  }

  /// تصاویر گالری همین مدرسه برای جعبهٔ پیش‌نمایش.
  Future<void> _loadGalleryPreview() async {
    try {
      final dynamic response = await ApiClient.get('/api/v1/gallery/');
      final List<dynamic> items;
      if (response is List) {
        items = response;
      } else if (response is Map && response['results'] is List) {
        items = response['results'] as List<dynamic>;
      } else {
        items = const <dynamic>[];
      }

      final List<String> urls = items
          .whereType<Map>()
          .map((Map item) =>
              (item['watermarked_file'] ?? item['file'] ?? '').toString().trim())
          .where((String url) => url.isNotEmpty)
          .toList(growable: false);

      if (!mounted) return;
      setState(() {
        _previewImages = urls;
        _previewIndex = 0;
      });
      _startPreviewTimer();
    } catch (_) {
      if (!mounted) return;
      setState(() => _previewImages = const <String>[]);
    }
  }

  void _startPreviewTimer() {
    _previewTimer?.cancel();
    if (_previewImages.length < 2) return;
    _previewTimer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (!mounted || _previewImages.length < 2) return;
      setState(() {
        _previewIndex = (_previewIndex + 1) % _previewImages.length;
      });
    });
  }

  List<dynamic> _slot(String key) {
    final dynamic value = _banners[key];
    return value is List ? value : const <dynamic>[];
  }

  void _open(Widget page) => ShellRouter.push(context, page);

  Future<void> _refresh() async {
    await Future.wait(<Future<void>>[_loadBanners(), _loadGalleryPreview()]);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: ShellRouter.subpageAppBar(context, 'رسانه و نشریه'),
      backgroundColor: ShellRouter.pageBackground(context, theme),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          children: <Widget>[
            // ۱) سه بنر دایره‌ای
            if (_loadingBanners)
              const SizedBox(
                height: 110,
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: BannerSlotWidget(
                        slot: 'circle_1', slides: _slot('circle_1')),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: BannerSlotWidget(
                        slot: 'circle_2', slides: _slot('circle_2')),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: BannerSlotWidget(
                        slot: 'circle_3', slides: _slot('circle_3')),
                  ),
                ],
              ),
            const SizedBox(height: 18),

            // ۲) کاشی گالری + جعبهٔ پیش‌نمایش چرخشی
            SizedBox(
              height: 156,
              child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  flex: 4,
                  child: _MediaTile(
                    title: 'گالری تصاویر',
                    subtitle: 'تصاویر رویدادها و فعالیت‌های مدرسه',
                    asset: TileSkinStore.asset('gallery'),
                    icon: Icons.photo_library_outlined,
                    gradient: const <Color>[
                      Color(0xFF7C3AED),
                      Color(0xFFB94BFF),
                    ],
                    onTap: () => _open(const GalleryDetailScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 5,
                  child: _GalleryPreviewBox(
                    images: _previewImages,
                    index: _previewIndex,
                    onTap: () => _open(const GalleryDetailScreen()),
                  ),
                ),
              ],
              ),
            ),
            const SizedBox(height: 16),

            // ۳) سه کاشی نشریه/پادکست/روزنامه دیواری
            IntrinsicHeight(
              child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _MediaTile(
                    title: 'نشریه دیجیتال',
                    asset: TileSkinStore.asset('magazine'),
                    icon: Icons.menu_book_outlined,
                    gradient: const <Color>[
                      Color(0xFF1D4ED8),
                      Color(0xFF3B82F6),
                    ],
                    compact: true,
                    onTap: () => _open(const DigitalMagazineScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MediaTile(
                    title: 'پادکست',
                    asset: TileSkinStore.asset('podcast'),
                    icon: Icons.podcasts_outlined,
                    gradient: const <Color>[
                      Color(0xFFB45309),
                      Color(0xFFF59E0B),
                    ],
                    compact: true,
                    onTap: () => _open(const PodcastScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MediaTile(
                    title: 'روزنامه دیواری',
                    asset: TileSkinStore.asset('newspaper'),
                    icon: Icons.article_outlined,
                    gradient: const <Color>[
                      Color(0xFF047857),
                      Color(0xFF10B981),
                    ],
                    compact: true,
                    onTap: () => _open(const WallNewspaperScreen()),
                  ),
                ),
              ],
              ),
            ),
            const SizedBox(height: 18),

            // ۴) دو بنر مستطیلی
            BannerSlotWidget(
                slot: 'rectangle_1', slides: _slot('rectangle_1')),
            const SizedBox(height: 10),
            BannerSlotWidget(
                slot: 'rectangle_2', slides: _slot('rectangle_2')),
          ],
        ),
      ),
    );
  }
}

/// کاشی رسانه با تصویر بسته‌بندی‌شده و گرادیان رنگی.
class _MediaTile extends StatelessWidget {
  const _MediaTile({
    required this.title,
    required this.asset,
    required this.icon,
    required this.gradient,
    required this.onTap,
    this.subtitle,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final String asset;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 14,
            vertical: compact ? 10 : 6,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: SizedBox(
                  width: compact ? 76 : 92,
                  height: compact ? 76 : 92,
                  child: Image.asset(
                    asset,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        Icon(icon, color: Colors.white, size: compact ? 26 : 32),
                  ),
                ),
              ),
              SizedBox(height: compact ? 8 : 10),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 11.5 : 14,
                  fontWeight: FontWeight.bold,
                  height: 1.5,
                ),
              ),
              if (subtitle != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 10.5,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// جعبهٔ پیش‌نمایش گالری؛ هر ۳ ثانیه تصویر عوض می‌شود.
class _GalleryPreviewBox extends StatelessWidget {
  const _GalleryPreviewBox({
    required this.images,
    required this.index,
    required this.onTap,
  });

  final List<String> images;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? url =
        images.isEmpty ? null : images[index % images.length];

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: theme.brightness == Brightness.dark
                  ? Colors.white12
                  : Colors.black12,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: SizedBox.expand(
            child: url == null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.photo_library_outlined,
                            size: 34, color: theme.hintColor),
                        const SizedBox(height: 8),
                        Text(
                          'هنوز تصویری ثبت نشده',
                          style: TextStyle(
                              fontSize: 11, color: theme.hintColor),
                        ),
                      ],
                    ),
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    child: CachedNetworkImage(
                      key: ValueKey<String>(url),
                      imageUrl: url,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: (_, __) => const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Center(
                        child: Icon(Icons.broken_image_outlined,
                            color: theme.hintColor),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
