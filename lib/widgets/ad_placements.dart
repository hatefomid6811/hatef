import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../services/api_client.dart';
import '../utils/app_ui_standards.dart';
import 'hatef_motion.dart';

const _endpoint = '/api/v1/banners/placements/';

Offset adSlideEntry(String code, int index) =>
    const {'D1', 'D4', 'D7', 'D10', 'D13'}.contains(code)
        ? const [Offset(1, 0), Offset(0, -1), Offset(-1, 0)][index]
        : Offset.zero;

/// Each row is in physical left-to-right order, even in RTL pages.
class AdPlacementRows extends StatefulWidget {
  const AdPlacementRows(this.rows, {super.key, this.fallbacks = const {}});
  final List<List<String>> rows;
  final Map<String, Widget> fallbacks;

  @override
  State<AdPlacementRows> createState() => _AdPlacementRowsState();
}

class _AdPlacementRowsState extends State<AdPlacementRows>
    with WidgetsBindingObserver {
  static final _pending = <String, Future<dynamic>>{};
  Map<String, dynamic> _data = const {};
  Timer? _refresh;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ApiClient.tenantChanges.addListener(_tenantChanged);
    unawaited(_load());
    _refresh = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  void _tenantChanged() {
    setState(() => _data = const {});
    unawaited(_load());
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final tenant = '${ApiClient.baseUrl}|${ApiClient.tenantId}';
    final request = _pending.putIfAbsent(tenant,
        () => ApiClient.get(_endpoint, auth: false));
    try {
      final data = await request;
      if (mounted && generation == _generation && data is Map<String, dynamic>) {
        setState(() => _data = data);
      }
    } catch (_) {
      if (mounted && generation == _generation) setState(() => _data = const {});
    } finally {
      if (identical(_pending[tenant], request)) _pending.remove(tenant);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  @override
  void dispose() {
    _refresh?.cancel();
    ApiClient.tenantChanges.removeListener(_tenantChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Map<String, dynamic>? _campaign(String code) {
    final data = _data[code];
    if (data is! Map<String, dynamic> || data['id'] is! int) return null;
    final slides = data['slides'];
    if (slides is! List || slides.length != 3) return null;
    if (!slides.every((slide) =>
        slide is Map<String, dynamic> &&
        slide['id'] is int &&
        slide['image'] is String &&
        (slide['image'] as String).isNotEmpty)) {
      return null;
    }
    return data;
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final row in widget.rows)
            if (row.any((code) => _campaign(code) != null))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    for (var i = 0; i < row.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: _placement(row[i])),
                    ],
                  ],
                ),
              )
            else if (row.isNotEmpty && widget.fallbacks.containsKey(row.first))
              widget.fallbacks[row.first]!,
        ],
      );

  Widget _placement(String code) {
    final data = _campaign(code);
    if (data == null) return const SizedBox.shrink();
    final slides = (data['slides'] as List).cast<Map<String, dynamic>>();
    return KeyedSubtree(
      key: ValueKey(code),
      child: _AdPlacement(
        key: ValueKey('${ApiClient.tenantId}:$code:${data['id']}'),
        code: code,
        slides: slides,
        total: (data['view_count'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

class _AdPlacement extends StatefulWidget {
  const _AdPlacement({super.key, required this.code, required this.slides, required this.total});
  final String code;
  final List<Map<String, dynamic>> slides;
  final int total;

  @override
  State<_AdPlacement> createState() => _AdPlacementState();
}

class _AdPlacementState extends State<_AdPlacement> with WidgetsBindingObserver {
  final _counted = <int>{};
  final _visibilityKey = UniqueKey();
  var _index = 0;
  int? _renderedSlide;
  var _visible = false;
  var _tickerEnabled = false;
  var _foreground = true;
  var _total = 0;
  Timer? _timer;

  bool get _live => _visible && _foreground && _tickerEnabled;

  @override
  void initState() {
    super.initState();
    _total = widget.total;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant _AdPlacement oldWidget) {
    super.didUpdateWidget(oldWidget);
    _total = math.max(_total, widget.total);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tab = context.dependOnInheritedWidgetOfExactType<HomeTileVisibility>();
    _tickerEnabled = TickerMode.of(context) && (tab?.visible ?? true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncTimer();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncTimer();
  }

  void _syncTimer() {
    if (!_live) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_live || ModalRoute.of(context)?.isCurrent == false) return;
      setState(() {
        _index = (_index + 1) % 3;
        _renderedSlide = null;
      });
    });
    unawaited(_record());
  }

  Future<void> _record() async {
    if (!_live || ModalRoute.of(context)?.isCurrent == false) return;
    final id = widget.slides[_index]['id'];
    if (id is! int || id != _renderedSlide || !_counted.add(id)) return;
    try {
      final data = await ApiClient.post('${_endpoint}slides/$id/view/', {}, auth: false);
      if (mounted && data is Map && data['view_count'] is num) {
        setState(() => _total = math.max(_total, (data['view_count'] as num).toInt()));
      }
    } catch (_) {
      _counted.remove(id);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.slides[_index];
    final circle = widget.code.startsWith('D');
    final motion = ReducedMotionHelper.shouldReduceMotion(context)
        ? Offset.zero : adSlideEntry(widget.code, _index);
    final uri = Uri.tryParse('${s['link'] ?? ''}');
    final link = uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.hasAuthority ? uri : null;
    final image = CachedNetworkImage(
      imageUrl: '${s['image']}', fit: BoxFit.cover,
      imageBuilder: (context, provider) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || widget.slides[_index]['id'] != s['id'] || s['id'] is! int) return;
          _renderedSlide = s['id'] as int;
          unawaited(_record());
        });
        return Image(image: provider, fit: BoxFit.cover);
      },
      errorWidget: (_, __, ___) => const SizedBox.shrink(),
    );
    return VisibilityDetector(
      key: _visibilityKey,
      onVisibilityChanged: (info) {
        if (!mounted) return;
        _visible = info.visibleFraction >= 0.5;
        _syncTimer();
      },
      child: AspectRatio(
        aspectRatio: widget.code.startsWith('M') ? 2.55 : 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(circle ? 999 : 12),
          child: GestureDetector(
            onTap: link == null ? null : () async {
              try { await launchUrl(link, mode: LaunchMode.externalApplication); } catch (_) {}
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<Offset>(
                  key: ValueKey(s['id']),
                  tween: Tween(begin: motion, end: Offset.zero),
                  duration: motion == Offset.zero ? Duration.zero : const Duration(milliseconds: 350),
                  builder: (_, offset, child) => FractionalTranslation(translation: offset, child: child),
                  child: image,
                ),
                Positioned(
                  bottom: 5, left: 0, right: 0,
                  child: Center(child: DecoratedBox(
                    decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      child: Text('$_total بازدید', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  )),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
