import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import '../utils/app_ui_standards.dart';
import 'banner_fallback.dart';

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
  });

  /// شناسه جایگاه: circle_1 | circle_2 | circle_3 | rectangle_1 | rectangle_2
  final String slot;

  /// لیست اسلایدهای همان جایگاه، به همان شکل خام پاسخ API گروه‌بندی‌شده.
  final List<dynamic> slides;
  final String viewEndpointBase;

  @override
  State<BannerSlotWidget> createState() => _BannerSlotWidgetState();
}

class _BannerSlotWidgetState extends State<BannerSlotWidget> {
  /// جلوگیری از ثبت چندباره بازدید یک جایگاه در طول یک اجرای برنامه.
  static final Set<String> _registeredSlots = <String>{};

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
    _autoPlayEnabled = TickerMode.of(context) &&
        !ReducedMotionHelper.shouldReduceMotion(context);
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
      duration: const Duration(milliseconds: 800),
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

  Future<void> _recordSlotView() async {
    final int? referenceId = _referenceId;
    if (referenceId == null) {
      return;
    }

    final String key = '${widget.viewEndpointBase}/${widget.slot}#$referenceId';
    if (!_registeredSlots.add(key)) {
      return;
    }

    try {
      final dynamic response = await ApiClient.post(
        '${widget.viewEndpointBase}/$referenceId/view/',
        const <String, dynamic>{},
      );

      final int? serverCount = _extractViewCount(response);
      if (!mounted ||
          key != '${widget.viewEndpointBase}/${widget.slot}#$_referenceId') {
        return;
      }
      if (serverCount != null) {
        setState(() => _slotViewCount = serverCount);
      }
    } catch (_) {
      _registeredSlots.remove(key);
    }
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
  Widget _slideImage(dynamic slide) {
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
          onPageChanged: (_) => _recordSlotView(),
          itemBuilder: (context, page) =>
              _slideImage(widget.slides[page % count]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = _slideCount;
    if (count == 0) return BannerFallback(slot: widget.slot);

    final pill = IgnorePointer(
      child: FittedBox(fit: BoxFit.scaleDown, child: _viewPill()),
    );
    final pages = _carousel(count);

    if (_isCircle) {
      return AspectRatio(
        aspectRatio: 1,
        child: ClipOval(
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: pages,
              ),
              // مربعِ داخل دایره، نشان را پایین‌چپ و دور از لبهٔ برش نگه می‌دارد.
              FractionallySizedBox(
                widthFactor: 0.70,
                heightFactor: 0.70,
                child: Align(alignment: Alignment.bottomLeft, child: pill),
              ),
            ],
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: 2.55,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            pages,
            Padding(
              padding: const EdgeInsets.all(8),
              child: Align(alignment: Alignment.bottomLeft, child: pill),
            ),
          ],
        ),
      ),
    );
  }
}
