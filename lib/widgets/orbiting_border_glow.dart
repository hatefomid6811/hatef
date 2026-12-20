import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/app_ui_standards.dart';

/// Paints a white glint with a golden trail along a rounded frame.
class OrbitingBorderGlow extends StatefulWidget {
  const OrbitingBorderGlow({
    super.key,
    required this.child,
    required this.borderRadius,
    this.inset = 1.8,
    this.outlineColor,
    this.softGold = false,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final double inset;
  final Color? outlineColor;
  final bool softGold;

  @override
  State<OrbitingBorderGlow> createState() => _OrbitingBorderGlowState();
}

class _OrbitingBorderGlowState extends State<OrbitingBorderGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  bool _animate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animate = TickerMode.of(context) &&
        !ReducedMotionHelper.shouldReduceMotion(context);
    if (!_animate) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        foregroundPainter: _OrbitingBorderPainter(
          progress: _animate ? _motion : null,
          borderRadius: widget.borderRadius,
          inset: widget.inset,
          outlineColor: widget.outlineColor,
          softGold: widget.softGold,
        ),
        child: RepaintBoundary(child: widget.child),
      ),
    );
  }
}

class _OrbitingBorderPainter extends CustomPainter {
  _OrbitingBorderPainter({
    required this.progress,
    required this.borderRadius,
    required this.inset,
    required this.outlineColor,
    required this.softGold,
  }) : super(repaint: progress);

  final Animation<double>? progress;
  final BorderRadius borderRadius;
  final double inset;
  final Color? outlineColor;
  final bool softGold;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide <= inset * 2) return;

    final frame =
        borderRadius.toRRect(Offset.zero & size).scaleRadii().deflate(inset);
    final outline = outlineColor;
    if (outline != null) {
      canvas.drawRRect(
        frame,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke,
      );
    }
    final motion = progress;
    if (motion == null) return;

    final metric = (Path()..addRRect(frame)).computeMetrics().first;
    final length = metric.length;
    final head = motion.value * length;
    final tailLength = (length * 0.28).clamp(0.0, 240.0).toDouble();

    // Join both parts when the trail straddles the start of the contour.
    Path segment(double start, double end) {
      final wrappedStart = start % length;
      final wrappedEnd = wrappedStart + (end - start);
      if (wrappedEnd <= length) {
        return metric.extractPath(wrappedStart, wrappedEnd);
      }
      return metric.extractPath(wrappedStart, length)
        ..extendWithPath(
            metric.extractPath(0, wrappedEnd - length), Offset.zero);
    }

    if (softGold) {
      _paintSoftGold(canvas, segment, head, tailLength, motion.value);
      return;
    }

    canvas.drawPath(
      segment(head - tailLength * 0.82, head),
      Paint()
        ..color = const Color(0xD9FF8A18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    const steps = 24;
    const tailColor = Color(0xFFFF8A18);
    const headColor = Color(0xFFFFE06A);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < steps; i++) {
      final fraction = (i + 1) / steps;
      final end = head - tailLength * (1 - fraction);
      final start = end - tailLength / steps;
      stroke
        ..strokeWidth = 2 + 2.6 * fraction
        ..color =
            Color.lerp(tailColor, headColor, fraction)!.withOpacity(fraction);
      canvas.drawPath(segment(start, end), stroke);
    }

    canvas.drawPath(
      segment(head - tailLength * 0.10, head),
      Paint()
        ..color = const Color(0xFFFFFCED)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintSoftGold(
    Canvas canvas,
    Path Function(double, double) segment,
    double head,
    double tailLength,
    double progress,
  ) {
    // Periodic changes make the streak stretch and shimmer without flashing.
    final phase = 2 * math.pi * progress;
    final stretch = 1 + 0.15 * math.sin(phase - 0.6);
    final gleam = 0.90 + 0.06 * math.sin(2 * phase + 0.5);
    final span = tailLength * stretch;
    final start = head - span * 0.84;
    final halo = Paint()
      ..color = const Color(0xFFC58C3E).withOpacity(0.39 * gleam)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5.5 * stretch
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
    canvas.drawPath(segment(start + span * 0.33, head), halo);

    const steps = 36;
    const bronze = Color(0xFFB67A32);
    const gold = Color(0xFFE9BB72);
    final stroke = Paint()..style = PaintingStyle.stroke;
    for (var i = 0; i < steps; i++) {
      final t = (i + 0.5) / steps;
      final ramp = t < 0.78 ? t / 0.78 : (1 - t) / 0.22;
      final envelope = ramp * ramp * (3 - 2 * ramp);
      stroke
        ..strokeWidth = (0.8 + 2.4 * envelope) * stretch
        ..color =
            Color.lerp(bronze, gold, envelope)!.withOpacity(gleam * envelope);
      canvas.drawPath(
        segment(start + span * i / steps, start + span * (i + 1.05) / steps),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitingBorderPainter oldDelegate) {
    return progress != oldDelegate.progress ||
        borderRadius != oldDelegate.borderRadius ||
        inset != oldDelegate.inset ||
        outlineColor != oldDelegate.outlineColor ||
        softGold != oldDelegate.softGold;
  }
}
