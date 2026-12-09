import "package:flutter/material.dart";

/// نوار اطلاع‌رسانی متحرک (مارکی، سازگار با RTL).
///
/// تا ۴ پیام مجزا پشتیبانی می‌شود؛ پیام‌ها بالادست در [SchoolHeader] با
/// جداکنندهٔ «||» به هم متصل می‌شوند و مدیر مدرسه آن‌ها را از طریق
/// `PATCH /api/v1/tenant/ticker/` با `ticker_text = "m1||m2||m3||m4"` ویرایش می‌کند.
class Ticker extends StatefulWidget {
  const Ticker({
    super.key,
    required this.text,
    this.height = 50.0,
    this.backgroundColor,
    this.foregroundColor,
    this.fontSize = 13.0,
  });

  final String text;

  /// ارتفاع نوار؛ در هدر فشرده مقدار کمتری داده می‌شود.
  final double height;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double fontSize;

  @override
  State<Ticker> createState() => _TickerState();
}

class _TickerState extends State<Ticker> with SingleTickerProviderStateMixin {
  final ScrollController _controller = ScrollController();
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 18))
      ..addListener(_onTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          // حلقهٔ RTL: بازگشت به ابتدا برای مارکی یکدست.
          if (_controller.hasClients) _controller.jumpTo(0);
          _anim.forward(from: 0);
        }
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _onTick() {
    if (!_controller.hasClients) return;
    final max = _controller.position.maxScrollExtent;
    if (max <= 0) return;
    _controller.jumpTo(_anim.value * max);
  }

  void _start() {
    if (!mounted || !_controller.hasClients) return;
    final max = _controller.position.maxScrollExtent;
    if (max <= 0) return;
    _anim.duration = Duration(seconds: (max / 40).round().clamp(8, 40));
    _anim.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant Ticker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _anim.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_controller.hasClients) _controller.jumpTo(0);
        _start();
      });
    }
  }

  @override
  void dispose() {
    _anim.removeListener(_onTick);
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = widget.backgroundColor ?? scheme.primaryContainer;
    final fg = widget.foregroundColor ?? scheme.onPrimaryContainer;

    return Container(
      height: widget.height,
      width: double.infinity,
      color: bg,
      alignment: Alignment.center,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Text(
            widget.text,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(color: fg, fontSize: widget.fontSize),
          ),
        ),
      ),
    );
  }
}
