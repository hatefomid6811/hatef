import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_client.dart';

/// ویجت نمایش یک جایگاه بنر (Slot).
///
/// دو رفتار کلیدی این نسخه:
/// ۱) لمس هر اسلاید، لینک اختصاصی همان بنر را باز می‌کند (در صورت وجود).
/// ۲) آمار بازدید در سطح «جایگاه» ثبت می‌شود و مرجع آن اسلاید اول همان
///    جایگاه است؛ بنابراین عدد نمایش‌داده‌شده برای همه اسلایدهای یک جایگاه
///    یکسان است.
class BannerSlotWidget extends StatefulWidget {
  const BannerSlotWidget({
    super.key,
    required this.slot,
    required this.slides,
  });

  /// شناسه جایگاه: circle_1 | circle_2 | circle_3 | rectangle_1 | rectangle_2
  final String slot;

  /// لیست اسلایدهای همان جایگاه، به همان شکل خام پاسخ API گروه‌بندی‌شده.
  final List<dynamic> slides;

  @override
  State<BannerSlotWidget> createState() => _BannerSlotWidgetState();
}

class _BannerSlotWidgetState extends State<BannerSlotWidget> {
  /// جلوگیری از ثبت چندباره بازدید یک جایگاه در طول یک اجرای برنامه.
  /// کلید = "<slot>#<referenceId>"
  static final Set<String> _registeredSlots = <String>{};

  final PageController _controller = PageController();

  Timer? _autoPlayTimer;
  int _currentIndex = 0;
  int? _slotViewCount;
  bool _isLaunching = false;

  bool get _isCircle => widget.slot.startsWith('circle_');

  List<dynamic> get _slides => widget.slides.take(3).toList(growable: false);

  double get _slotHeight => _isCircle ? 132 : 168;

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
    _recordSlotView();
  }

  @override
  void didUpdateWidget(covariant BannerSlotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool slotChanged = oldWidget.slot != widget.slot;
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
  // نیازمندی ۲ : آمار جایگاه بر مبنای اسلاید اول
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

  Future<void> _recordSlotView() async {
    final int? referenceId = _referenceId;
    if (referenceId == null) {
      return;
    }

    final String key = '${widget.slot}#$referenceId';
    if (!_registeredSlots.add(key)) {
      return;
    }

    try {
      // امضای ApiClient.instance.post در نسخه فعلی پروژه: (path, body)
      // اگر امضای موجود در پروژه متفاوت است، تنها همین فراخوانی را
      // مطابق امضای واقعی سرویس اصلاح کنید و بقیه منطق را تغییر ندهید.
      final dynamic response = await ApiClient.instance.post(
        '/api/v1/banners/$referenceId/view/',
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
      // در صورت خطای شبکه اجازه بده دفعه بعد دوباره تلاش شود.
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
  // نیازمندی ۱ : لینک اختصاصی هر بنر
  // ------------------------------------------------------------------
  String? _linkOf(dynamic slide) {
    if (slide is! Map) {
      return null;
    }
    final String link = (slide['link'] ?? '').toString().trim();
    if (link.isEmpty) {
      return null;
    }
    // پشتیبانی از لینک بدون پروتکل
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
      bool opened =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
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
  @override
  Widget build(BuildContext context) {
    if (_slides.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: _slotHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_isCircle ? 16 : 12),
            child: PageView.builder(
              controller: _controller,
              itemCount: _slides.length,
              onPageChanged: (int index) {
                setState(() => _currentIndex = index);
                // در تغییر اسلاید هم مرجع آماری همان جایگاه ثبت/همگام می‌شود.
                _recordSlotView();
              },
              itemBuilder: (BuildContext context, int index) {
                final dynamic slide = _slides[index];
                final String? imageUrl = _imageOf(slide);
                final String? link = _linkOf(slide);

                final Widget imageChild = imageUrl == null
                    ? const ColoredBox(
                        color: Color(0xFFEEEEEE),
                        child: Center(
                          child: Icon(Icons.image_not_supported_outlined),
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (BuildContext context, String url) =>
                            const ColoredBox(
                          color: Color(0xFFF2F2F2),
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        ),
                        errorWidget: (BuildContext context, String url,
                                Object error) =>
                            const ColoredBox(
                          color: Color(0xFFEEEEEE),
                          child: Center(
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      );

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: link == null ? null : () => _openLink(link),
                  child: imageChild,
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'تعداد بازدید: $_displayCount',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_slides.length > 1)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List<Widget>.generate(_slides.length, (int i) {
                  final bool active = i == _currentIndex;
                  return Container(
                    width: active ? 14 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: active
                          ? Theme.of(context).colorScheme.primary
                          : Colors.black26,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
          ],
        ),
      ],
    );
  }
}
