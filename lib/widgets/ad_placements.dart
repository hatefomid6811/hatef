import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_client.dart';

Offset adSlideEntry(String code, int index) =>
    const {'D1', 'D4', 'D7', 'D10', 'D13'}.contains(code)
        ? const [Offset(1, 0), Offset(0, -1), Offset(-1, 0)][index]
        : Offset.zero;

class AdPlacementRows extends StatefulWidget {
  const AdPlacementRows(this.rows, {super.key});
  final List<List<String>> rows;

  @override
  State<AdPlacementRows> createState() => _AdPlacementRowsState();
}

class _AdPlacementRowsState extends State<AdPlacementRows> {
  Map<String, dynamic> _data = const {};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final data = await ApiClient.get('/api/v1/banners/placements/', auth: false);
      if (mounted && data is Map<String, dynamic>) setState(() => _data = data);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final row in widget.rows)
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
            ),
        ],
      );

  Widget _placement(String code) {
    final data = _data[code];
    if (data is! Map<String, dynamic> || data['slides'] is! List) return const SizedBox.shrink();
    final slides = (data['slides'] as List).whereType<Map<String, dynamic>>().toList();
    if (slides.isEmpty) return const SizedBox.shrink();
    final total = (data['view_count'] as num?)?.toInt() ?? 0;
    return _AdWidget(code: code, slides: slides, total: total);
  }
}

class _AdWidget extends StatefulWidget {
  const _AdWidget({required this.code, required this.slides, required this.total});
  final String code;
  final List<Map<String, dynamic>> slides;
  final int total;

  @override
  State<_AdWidget> createState() => _AdWidgetState();
}

class _AdWidgetState extends State<_AdWidget> {
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % widget.slides.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.slides[_index % widget.slides.length];
    final circle = widget.code.startsWith('D');
    return AspectRatio(
      aspectRatio: widget.code.startsWith('M') ? 2.55 : 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(circle ? 999 : 12),
        child: GestureDetector(
          onTap: () async {
            final uri = Uri.tryParse('${s['link'] ?? ''}');
            if (uri != null) { try { await launchUrl(uri, mode: LaunchMode.externalApplication); } catch (_) {} }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(imageUrl: '${s['image']}', fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox.shrink()),
              Positioned(
                bottom: 5, left: 0, right: 0,
                child: Center(child: DecoratedBox(
                  decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(10)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    child: Text('${widget.total} بازدید', style: const TextStyle(color: Colors.white, fontSize: 10)),
                  ),
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
