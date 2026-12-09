import "package:flutter/material.dart";

/// نوار اطلاع‌رسانی متحرک (مارکی، سازگار با RTL).
///
/// تا ۴ پیام مجزا پشتیبانی می‌شود؛ پیام‌ها بالادست در [SchoolHeader] با
/// جداکنندهٔ «||» به هم متصل می‌شوند و مدیر مدرسه آن‌ها را از طریق
/// `PATCH /api/v1/tenant/ticker/` با `ticker_text = "m1||m2||m3||m4"` ویرایش می‌کند.
///
/// جهت حرکت: متن فارسی از چپ به راست حرکت می‌کند (ورود از لبهٔ چپ، خروج از
/// لبهٔ راست). برای این کار در RTL از انتهای دامنهٔ اسکرول شروع می‌کنیم و به
/// ابتدای آن می‌رسیم؛ یعنی `offset = max * (1 - value)`.
class Ticker extends StatefulWidget {
  const Ticker({
    super.key,
    required this.text,
    this.height = 50.0,
    this.backgroundColor,
    this.foregroundColor,
    this.fontSize = 14.0,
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
          // حلقهٔ یکدست: بازگشت به نقطهٔ شروع حرکت (انتهای دامنه در RTL).
          _jumpToStart();
          _anim.forward(from: 0);
        }
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  bool get _isRtl =>
      Directionality.maybeOf(context)?.textDirection == TextDirection.rtl;

  /// نقطهٔ شروع حرکت: در RTL انتهای دامنه (سمت چپ)، در LTR ابتدای آن.
  void _jumpToStart() {
    if (!_controller.hasClients) return;
    final max = _controller.position.maxScrollExtent;
    _controller.jumpTo(_isRtl ? max : 0);
  }

  void _onTick() {
    if (!_controller.hasClients) return;
    final max = _controller.position.maxScrollExtent;
    if (max <= 0) return;
    final v = _anim.value.clamp(0.0, 1.0);
    // RTL: از max به 0 → حرکت متن به سمت راست. LTR: از 0 به max.
    _controller.jumpTo(_isRtl ? max * (1 - v) : max * v);
  }

  void _start() {
    if (!mounted || !_controller.hasClients) return;
    final max = _controller.position.maxScrollExtent;
    if (max <= 0) return;
    _anim.duration = Duration(seconds: (max / 40).round().clamp(8, 40));
    _jumpToStart();
    _anim.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant Ticker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _anim.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _jumpToStart();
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
            style: TextStyle(
              color: fg,
              fontSize: widget.fontSize,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}
