import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import '../utils/app_ui_standards.dart';
import 'banner_fallback.dart';

enum BannerSlideEntry { fromRight, fromTop, fromLeft }

/// ویجت نمایش یک جایگاه بنر (Slot) مطابق طرح تأییدشدهٔ کاربر.
///
/// - جایگاه‌های `circle_*` دایره‌ای و `rectangle_*` مستطیل گوشه‌گرد هستند.
/// - شمارندهٔ بازدید هر دو نوع در پایین سمت چپ بنر قرار دارد.
/// - لمس هر اسلاید، لینک اختصاصی همان بنر را باز می‌کند.
/// - آمار بازدید در سطح «جایگاه» ثبت می‌شود و مرجع آن اسلاید اول است.
class BannerSlotWidget extends StatefulWidget {
  const BannerSlotWidget({
    super.key,
    required this.slot,
    required this.slides,
    this.viewEndpointBase = '/api/v1/banners',
    this.slideEntry,
    this.slideDuration = const Duration(milliseconds: 800),
    this.rectangleAspectRatio = 2.55,
  });

  /// شناسهٔ جایگاه، مانند circle_1 یا rectangle_3.
  final String slot;

  /// لیست اسلایدهای همان جایگاه، به همان شکل خام پاسخ API گروه‌بندی‌شده.
  final List<dynamic> slides;
  final String viewEndpointBase;

  /// لبهٔ فیزیکی ورود اسلاید بعدی، مستقل از زبان برنامه.
  final BannerSlideEntry? slideEntry;
  final Duration slideDuration;

  /// Width divided by height for rectangular slots; circles ignore this.
  final double rectangleAspectRatio;

  @override
  State<BannerSlotWidget> createState() => _BannerSlotWidgetState();
}

class _BannerSlotWidgetState extends State<BannerSlotWidget> {
  /// نتیجهٔ ثبت بازدید را بین نمونه‌های هم‌زمان و بازسازی‌های ویجت نگه می‌دارد.
  static final _viewRequests = <String, Future<int?>>{};

  // مضرب ۲ و ۳: اسلاید اول در شروع، با امکان ورق زدن دستی به هر دو سمت.
  static const int _initialPage = 6000;
  final PageController _controller = PageController(
    initialPage: _initialPage,
    keepPage: false,
  );
  final Set<int> _activePointers = <int>{};

  Timer? _autoPlayTimer;
  bool _autoPlayEnabled = false;
  int? _slotViewCount;
  bool _isLaunching = false;

  bool get _isCircle => widget.slot.startsWith('circle_');

  int get _slideCount => widget.slides.length.clamp(0, 3).toInt();

  @override
  void initState() {
    super.initState();
    _recordSlotView();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.of(context) &&
        !ReducedMotionHelper.shouldReduceMotion(context);
    if (enabled == _autoPlayEnabled) return;
    _autoPlayEnabled = enabled;
    _scheduleAutoPlay();
  }

  @override
  void didUpdateWidget(covariant BannerSlotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool slotChanged = oldWidget.slot != widget.slot ||
        oldWidget.viewEndpointBase != widget.viewEndpointBase;
    final bool referenceChanged =
        _referenceIdOf(oldWidget.slides) != _referenceId;
    if (slotChanged || referenceChanged) {
      _slotViewCount = null;
      _recordSlotView();
    }
    if (_slideCount < 2) _activePointers.clear();
    if (slotChanged ||
        referenceChanged ||
        oldWidget.slides.length != widget.slides.length) {
      _scheduleAutoPlay();
    }
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------
  // چرخش خودکار اسلایدها
  // ------------------------------------------------------------------
  void _scheduleAutoPlay() {
    _autoPlayTimer?.cancel();
    if (!_autoPlayEnabled || _slideCount < 2 || _activePointers.isNotEmpty) {
      return;
    }
    _autoPlayTimer = Timer(const Duration(seconds: 5), _advance);
  }

  void _advance() {
    if (!mounted) return;
    _scheduleAutoPlay();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!_autoPlayEnabled ||
        _slideCount < 2 ||
        _isLaunching ||
        _activePointers.isNotEmpty ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
        !_controller.hasClients ||
        !_controller.position.haveDimensions ||
        _controller.position.isScrollingNotifier.value) {
      return;
    }
    final page = _controller.page;
    if (page == null) return;

    // شمارهٔ صفحه همیشه یکی جلو می‌رود؛ فقط برای انتخاب عکس از % استفاده می‌شود.
    unawaited(_controller.animateToPage(
      page.round() + 1,
      duration: widget.slideDuration,
      curve: Curves.easeInOutCubic,
    ));
  }

  void _releasePointer(PointerEvent event) {
    _activePointers.remove(event.pointer);
    _scheduleAutoPlay();
  }

  // ------------------------------------------------------------------
  // آمار جایگاه بر مبنای اسلاید اول
  // ------------------------------------------------------------------
  int? get _referenceId => _referenceIdOf(widget.slides);

  int? _referenceIdOf(List<dynamic> slides) {
    if (slides.isEmpty) {
      return null;
    }
    final dynamic first = slides.first;
    if (first is! Map) {
      return null;
    }
    final dynamic raw = first['id'];
    if (raw is int) {
      return raw;
    }
    final String text = (raw ?? '').toString().trim();
    if (text.isEmpty) {
      return null;
    }
    return int.tryParse(text);
  }

  int get _referenceCountFromPayload {
    if (widget.slides.isEmpty) {
      return 0;
    }
    final dynamic first = widget.slides.first;
    if (first is! Map) {
      return 0;
    }
    final dynamic raw = first['view_count'];
    if (raw is int) {
      return raw;
    }
    return int.tryParse((raw ?? '').toString().trim()) ?? 0;
  }

  int get _displayCount => _slotViewCount ?? _referenceCountFromPayload;

  /// نمایش کوتاه شمارنده: 12500 → 12.5K
  String get _displayCountText {
    final int value = _displayCount;
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return '$value';
  }

  String? get _viewRequestKey {
    final id = _referenceId;
    return id == null
        ? null
        : '${ApiClient.tenantId}:${widget.viewEndpointBase}/${widget.slot}#$id';
  }

  Future<void> _recordSlotView() async {
    final id = _referenceId;
    final key = _viewRequestKey;
    if (id == null || key == null) return;

    final count = await _viewRequests.putIfAbsent(key, () async {
      try {
        final response = await ApiClient.post(
          '${widget.viewEndpointBase}/$id/view/',
          const <String, dynamic>{},
          auth: widget.viewEndpointBase != '/api/v1/banners',
        );
        return _extractViewCount(response);
      } catch (_) {
        _viewRequests.remove(key);
        return null;
      }
    });
    if (!mounted ||
        key != _viewRequestKey ||
        count == null ||
        count == _slotViewCount) {
      return;
    }
    setState(() => _slotViewCount = count);
  }

  int? _extractViewCount(dynamic response) {
    dynamic payload = response;

    if (payload is Map && payload['data'] is Map) {
      payload = payload['data'];
    }
    if (payload is! Map) {
      return null;
    }

    final dynamic raw = payload['view_count'];
    if (raw is int) {
      return raw;
    }
    return int.tryParse((raw ?? '').toString().trim());
  }

  // ------------------------------------------------------------------
  // لینک اختصاصی هر بنر
  // ------------------------------------------------------------------
  String? _linkOf(dynamic slide) {
    if (slide is! Map) {
      return null;
    }
    final String link = (slide['link'] ?? '').toString().trim();
    if (link.isEmpty) {
      return null;
    }
    if (link.startsWith('http://') ||
        link.startsWith('https://') ||
        link.startsWith('tel:') ||
        link.startsWith('mailto:')) {
      return link;
    }
    return 'https://$link';
  }

  String? _imageOf(dynamic slide) {
    if (slide is! Map) {
      return null;
    }
    final String image =
        (slide['image_url'] ?? slide['image'] ?? '').toString().trim();
    if (image.isEmpty) {
      return null;
    }
    return image;
  }

  Future<void> _openLink(String link) async {
    if (_isLaunching) {
      return;
    }
    final Uri? uri = Uri.tryParse(link);
    if (uri == null) {
      return;
    }

    _isLaunching = true;
    try {
      bool opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) {
        opened = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('امکان باز کردن لینک این بنر وجود ندارد.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('امکان باز کردن لینک این بنر وجود ندارد.')),
        );
      }
    } finally {
      _isLaunching = false;
    }
  }

  // ------------------------------------------------------------------
  // ساخت رابط کاربری
  // ------------------------------------------------------------------
  Widget _slideImage(dynamic slide, {int page = 0, int index = 0}) {
    final String? imageUrl = _imageOf(slide);
    final String? link = _linkOf(slide);

    final Widget imageChild = imageUrl == null
        ? const ColoredBox(
            color: Color(0xFFEEEEEE),
            child: Center(child: Icon(Icons.image_not_supported_outlined)),
          )
        : CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            placeholder: (BuildContext context, String url) => const ColoredBox(
              color: Color(0xFFF2F2F2),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (BuildContext context, String url, Object error) =>
                const ColoredBox(
              color: Color(0xFFEEEEEE),
              child: Center(child: Icon(Icons.broken_image_outlined)),
            ),
          );

    return GestureDetector(
      key: ValueKey(('banner-slide', page, index)),
      behavior: HitTestBehavior.opaque,
      onTap: link == null ? null : () => _openLink(link),
      child: imageChild,
    );
  }

  Widget _viewPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.visibility, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            _displayCountText,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _carousel(int count) {
    if (count == 1) return _slideImage(widget.slides.first);

    final rtl = Directionality.of(context) == TextDirection.rtl;
    final axis = widget.slideEntry == BannerSlideEntry.fromTop
        ? Axis.vertical
        : Axis.horizontal;
    final reverse = switch (widget.slideEntry) {
      BannerSlideEntry.fromTop => true,
      BannerSlideEntry.fromRight => rtl,
      BannerSlideEntry.fromLeft => !rtl,
      null => false,
    };

    return Listener(
      onPointerDown: (event) {
        _activePointers.add(event.pointer);
        _autoPlayTimer?.cancel();
      },
      onPointerUp: _releasePointer,
      onPointerCancel: _releasePointer,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: (notification) {
          if (notification.depth == 0) _scheduleAutoPlay();
          return false;
        },
        child: PageView.builder(
          key: ValueKey(
              (widget.slot, widget.viewEndpointBase, _referenceId, count)),
          controller: _controller,
          scrollDirection: axis,
          reverse: reverse,
          onPageChanged: (_) => _recordSlotView(),
          itemBuilder: (context, page) {
            final index = page % count;
            return _slideImage(widget.slides[index], page: page, index: index);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = _slideCount;
    if (count == 0) return BannerFallback(slot: widget.slot);

    final content = LayoutBuilder(
      builder: (context, constraints) {
        // The badge stays fixed while the images move. For the circle, inset
        // it just enough to keep the badge wholly inside the oval clip.
        final inset = _isCircle ? constraints.maxWidth * 0.16 : 8.0;
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: _carousel(count),
            ),
            Positioned(
              left: inset,
              bottom: inset,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (constraints.maxWidth - 2 * inset)
                      .clamp(0.0, constraints.maxWidth)
                      .toDouble(),
                ),
                child: IgnorePointer(
                  child: FittedBox(fit: BoxFit.scaleDown, child: _viewPill()),
                ),
              ),
            ),
          ],
        );
      },
    );

    return AspectRatio(
      aspectRatio: _isCircle ? 1 : widget.rectangleAspectRatio,
      child: _isCircle
          ? ClipOval(child: content)
          : ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: content,
            ),
    );
  }
}
