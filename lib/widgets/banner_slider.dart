import "package:flutter/material.dart";
import "package:cached_network_image/cached_network_image.dart";
import "package:url_launcher/url_launcher.dart";
import "../services/banner_service.dart";

/// Banner slider: exactly 3 slides, 3-second autoplay, tap opens telegram
/// support, and each slide shows its public view count visible to everyone.
class BannerSlider extends StatefulWidget {
  const BannerSlider({super.key, required BannerService bannerService}) : service = bannerService;
  final BannerService service;

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  late final PageController _pageController;
  List<Map<String, String>> _slides = BannerService.fallback;
  int _current = 0;
  final Set<String> _recorded = <String>{};

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadSlides();
    _autoplay();
  }

  Future<void> _loadSlides() async {
    final loaded = await widget.service.fetchBanners();
    if (!mounted || loaded.isEmpty) return;
    setState(() => _slides = loaded.take(3).toList());
    _recordCurrentView();
  }

  Future<void> _recordCurrentView() async {
    if (_slides.isEmpty || _current >= _slides.length) return;
    final id = _slides[_current]["id"];
    if (id == null || id.isEmpty || !_recorded.add(id)) return;
    final result = await widget.service.recordView(id);
    if (!mounted || result == null) return;
    final index = _slides.indexWhere((slide) => slide["id"] == id);
    if (index < 0) return;
    setState(() {
      _slides[index]["view_count"] = result["view_count"].toString();
    });
  }

  void _autoplay() async {
    while (mounted) {
      await Future<void>.delayed(const Duration(seconds: 3)); // 3-second autoplay
      if (!mounted || !_pageController.hasClients) continue;
      final next = (_current + 1) % _slides.length;
      await _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _openSupport() {
    launchUrl(Uri.parse(widget.service.telegramUrl), mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: 160,
        child: PageView.builder(
          controller: _pageController,
          itemCount: _slides.length, // exactly 3
          onPageChanged: (i) {
            setState(() => _current = i);
            _recordCurrentView();
          },
          itemBuilder: (context, i) {
            final s = _slides[i];
            return GestureDetector(
              onTap: _openSupport,
              child: Stack(fit: StackFit.expand, children: [
                CachedNetworkImage(imageUrl: s["image"]!, fit: BoxFit.cover, errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xff22335c))),
                Positioned(
                  bottom: 8, left: 8, right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    color: Colors.black45,
                    child: Row(children: [
                      Expanded(child: Text(s["title"]!, style: const TextStyle(color: Colors.white))),
                      const SizedBox(width: 8),
                      const Icon(Icons.visibility, size: 14, color: Colors.white70),
                      const SizedBox(width: 4),
                      Text(s["view_count"] ?? "0", style: const TextStyle(color: Colors.white, fontSize: 12)), // public view count
                    ]),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
      const SizedBox(height: 4),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < _slides.length; i++)
          Container(
            width: 8, height: 8, margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(shape: BoxShape.circle, color: i == _current ? Theme.of(context).colorScheme.primary : Colors.grey),
          ),
      ]),
    ]);
  }
}
