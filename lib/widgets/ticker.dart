import "package:flutter/material.dart";

/// Scrolling ticker strip (marquee style, RTL-safe) for school announcements.
/// Supports up to 4 distinct text messages, joined upstream (SchoolHeader);
/// messages 1..4 are editable by the admin via
/// PATCH /api/v1/tenant/ticker/ with ticker_text = "m1||m2||m3||m4".
class Ticker extends StatefulWidget {
  const Ticker({super.key, required this.text});
  final String text;

  @override
  State<Ticker> createState() => _TickerState();
}

class _TickerState extends State<Ticker> with SingleTickerProviderStateMixin {
  late final ScrollController _controller;
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 18))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          // RTL loop: restart from the start for a seamless marquee.
          _controller.jumpTo(0);
          _anim.forward();
        }
      })
      ..forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_controller.hasClients) return;
      final max = _controller.position.maxScrollExtent;
      if (max > 0) {
        _anim.duration = Duration(seconds: (max / 40).round().clamp(8, 40));
        _anim.animateTo(max, curve: Curves.linear);
      }
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.primaryContainer,
      height: 50.0,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Text(widget.text, style: TextStyle(color: scheme.onPrimaryContainer)),
        ),
      ),
    );
  }
}
