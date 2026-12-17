import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';
import 'banner_fallback.dart';

/// ویجت نمایش یک جایگاه بنر (Slot) مطابق طرح تأییدشدهٔ کاربر.
///
/// - جایگاه‌های `circle_*` به شکل **دایره** با شمارندهٔ بازدید روی خودِ دایره
///   (قرص کوچک بالای آن) نمایش داده می‌شوند.
/// - جایگاه‌های `rectangle_*` به شکل **مستطیل گوشه‌گرد** و بدون شمارنده.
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

  final PageController _controller = PageController();

  Timer? _autoPlayTimer;
  int _currentIndex = 0;
  int? _slotViewCount;
  bool _isLaunching = false;

  bool get _isCircle => widget.slot.startsWith('circle_');

  List<dynamic> get _slides => widget.slides.take(3).toList(growable: false);

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
    _recordSlotView();
  }

  @override
  void didUpdateWidget(covariant BannerSlotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool slotChanged = oldWidget.slot != widget.slot ||
        oldWidget.viewEndpointBase != widget.viewEndpointBase;
    final bool contentChanged = oldWidget.slides.length != widget.slides.length;
    if (slotChanged || contentChanged) {
      _currentIndex = 0;
      _slotViewCount = null;
      if (_controller.hasClients) {
        _controller.jumpToPage(0);
      }
      _startAutoPlay();
      _recordSlotView();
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
  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    if (_slides.length < 2) {
      return;
    }
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (Timer timer) {
      if (!mounted || !_controller.hasClients) {
        return;
      }
      final int next = (_currentIndex + 1) % _slides.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  // ------------------------------------------------------------------
  // آمار جایگاه بر مبنای اسلاید اول
  // ------------------------------------------------------------------
  int? get _referenceId {
    if (_slides.isEmpty) {
      return null;
    }
    final dynamic first = _slides.first;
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
    if (_slides.isEmpty) {
      return 0;
    }
    final dynamic first = _slides.first;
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
      if (!mounted) {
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
          const SnackBar(content: Text('امکان باز کردن لینک این بنر وجود ندارد.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('امکان باز کردن لینک این بنر وجود ندارد.')),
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

  @override
  Widget build(BuildContext context) {
    if (_slides.isEmpty) {
      return BannerFallback(slot: widget.slot);
    }

    final Widget pages = PageView.builder(
      controller: _controller,
      itemCount: _slides.length,
      onPageChanged: (int index) {
        setState(() => _currentIndex = index);
        _recordSlotView();
      },
      itemBuilder: (BuildContext context, int index) =>
          _slideImage(_slides[index]),
    );

    if (_isCircle) {
      // دایرهٔ کامل + شمارنده روی لبهٔ بالای دایره.
      return AspectRatio(
        aspectRatio: 1,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned.fill(
              child: ClipOval(
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: pages,
                ),
              ),
            ),
            Positioned(
              top: 6,
              left: 0,
              right: 0,
              child: Center(child: _viewPill()),
            ),
          ],
        ),
      );
    }

    // مستطیل گوشه‌گرد.
    return AspectRatio(
      aspectRatio: 2.55,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: pages,
      ),
    );
  }
}
