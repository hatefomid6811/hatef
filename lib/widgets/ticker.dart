import "dart:math" as math;

import "package:flutter/material.dart";

import '../utils/app_ui_standards.dart';

/// نوار اطلاع‌رسانی متحرک (مارکی).
///
/// جهت حرکت: متن از **لبهٔ چپ** وارد می‌شود و به سمت **راست** حرکت می‌کند
/// (خروج از لبهٔ راست). این جهت برای متن فارسی درست است.
///
/// روش پیاده‌سازی: متن به اندازهٔ کافی تکرار می‌شود تا همیشه عرض نوار پر باشد،
/// سپس کل نوار با `Transform.translate` به اندازهٔ یک «دوره» (عرض متن + فاصله)
/// جابه‌جا می‌شود. چون محتوا تکراری است، پرشِ انتهای انیمیشن دیده نمی‌شود و
/// حرکت بی‌وقفه ادامه پیدا می‌کند. برخلاف نسخهٔ قبلی، اگر متن از عرض نوار
/// کوتاه‌تر باشد هم حرکت انجام می‌شود (قبلاً `maxScrollExtent` صفر می‌شد و
/// نوار کاملاً بی‌حرکت می‌ماند).
class Ticker extends StatefulWidget {
  const Ticker({
    super.key,
    required this.text,
    this.height = 50.0,
    this.backgroundColor,
    this.foregroundColor,
    this.fontSize = 14.0,
    this.fadeEdges = false,
  });

  final String text;

  /// ارتفاع نوار؛ مطابق اسپک تأییدشده ۵۰ پیکسل.
  final double height;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double fontSize;

  /// محو کردن تدریجی دو لبهٔ نوار تا متنِ بریده در لبه‌ها دیده نشود.
  final bool fadeEdges;

  @override
  State<Ticker> createState() => _TickerState();
}

class _TickerState extends State<Ticker> with SingleTickerProviderStateMixin {
  static const double _gap = 56.0;
  static const double _speed = 42.0; // پیکسل بر ثانیه

  late final AnimationController _anim;
  double _period = 0;
  bool _reduceMotion = false;
  final Set<int> _touches = <int>{};

  void _updatePlayback() {
    if (_reduceMotion || _touches.isNotEmpty || _period == 0) {
      _anim.stop();
    } else if (!_anim.isAnimating) {
      _anim.forward(from: _anim.isCompleted ? 0 : _anim.value);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = ReducedMotionHelper.shouldReduceMotion(context);
    _updatePlayback();
  }

  @override
  void initState() {
    super.initState();
    _anim =
        AnimationController(vsync: this, duration: const Duration(seconds: 12))
          ..addListener(() {
            if (mounted) setState(() {});
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) {
              _anim.forward(from: 0);
            }
          });
  }

  @override
  void didUpdateWidget(covariant Ticker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.fontSize != widget.fontSize) {
      // متن عوض شده: انیمیشن را متوقف می‌کنیم و «دوره» را صفر می‌کنیم.
      // راه‌اندازی دوباره فقط از داخل build (پس از اندازه‌گیری متن جدید) انجام
      // می‌شود تا مدت‌زمان با عرض واقعی متن تنظیم شود؛ در غیر این صورت اولین
      // دور با مدت‌زمانِ متنِ قبلی (کوتاه) اجرا می‌شد و «تند» دیده می‌شد.
      _period = 0;
      _anim.stop();
      _anim.value = 0;
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  TextStyle _style(Color fg) => TextStyle(
        color: fg,
        fontSize: widget.fontSize,
        fontWeight: FontWeight.w600,
        height: 1.2,
      );

  double _measure(String text, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: TextDirection.rtl,
    )..layout();
    return painter.width;
  }

  void _ensureRunning(double period) {
    if (period <= 0) return;
    final bool changed = (period - _period).abs() >= 0.5;
    if (!changed) return;
    _period = period;
    // مدت‌زمان همیشه از عرض واقعی متن محاسبه می‌شود (سرعت ثابت ۴۲ px/s).
    _anim.stop();
    _anim.duration = Duration(
      milliseconds: (period / _speed * 1000).round().clamp(4000, 60000),
    );
    _anim.value = 0;
    _updatePlayback();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final Color bg = widget.backgroundColor ?? scheme.primaryContainer;
    final Color fg = widget.foregroundColor ?? scheme.onPrimaryContainer;
    final String text = widget.text.trim().isEmpty ? " " : widget.text;

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        _touches.add(event.pointer);
        _updatePlayback();
      },
      onPointerUp: (event) {
        _touches.remove(event.pointer);
        _updatePlayback();
      },
      onPointerCancel: (event) {
        _touches.remove(event.pointer);
        _updatePlayback();
      },
      child: Container(
        height: widget.height,
        width: double.infinity,
        color: bg,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double viewport = constraints.maxWidth;
            final TextStyle style = _style(fg);
            final double textWidth = _measure(text, style);
            final double period = math.max(textWidth + _gap, 1.0);

            // تعداد تکرار: عرض نوار + دو دوره، تا هیچ‌گاه جای خالی دیده نشود.
            final int copies =
                math.max(2, ((viewport + 2 * period) / period).ceil() + 1);

            // تا وقتی متن واقعی نرسیده (مثلاً پیش از پاسخ API) انیمیشن اجرا
            // نمی‌شود؛ وگرنه یک دورِ بسیار تند روی متن خالی دیده می‌شد.
            final bool hasText = widget.text.trim().isNotEmpty;
            if (!hasText || _reduceMotion) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: style),
                ),
              );
            }
            if (viewport > 0 && (period - _period).abs() >= 0.5) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _ensureRunning(period);
              });
            }

            // x از -period تا 0: متن از چپ وارد و به راست خارج می‌شود.
            final double x = -period * (1 - _anim.value);

            final Widget clipped = ClipRect(
              child: OverflowBox(
                alignment: Alignment.centerLeft,
                maxWidth: double.infinity,
                child: Transform.translate(
                  offset: Offset(x, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    textDirection: TextDirection.ltr,
                    children: <Widget>[
                      for (int i = 0; i < copies; i++)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: _gap),
                          child: Text(
                            text,
                            maxLines: 1,
                            softWrap: false,
                            textDirection: TextDirection.rtl,
                            style: style,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );

            if (!widget.fadeEdges) return clipped;

            // ماسک محو دو طرف: ۲۴ پیکسل ابتدا و انتها شفاف می‌شود.
            return ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (Rect bounds) => const LinearGradient(
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
                colors: <Color>[
                  Colors.transparent,
                  Colors.black,
                  Colors.black,
                  Colors.transparent,
                ],
                stops: <double>[0.0, 0.10, 0.90, 1.0],
              ).createShader(bounds),
              child: clipped,
            );
          },
        ),
      ),
    );
  }
}
