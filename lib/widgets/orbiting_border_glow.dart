import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/app_ui_standards.dart';

/// Paints a smooth moving ribbon with a warm highlight that travels along it.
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
    final span = math.min(length * 0.94, softGold ? 256.0 : 335.0);
    final head = motion.value * length;

    // Use the exact frame contour, including where the ribbon crosses the seam.
    Path segment(double from, double to) {
      final start = from % length;
      final end = start + (to - from);
      if (end <= length) return metric.extractPath(start, end);
      return metric.extractPath(start, length)
        ..extendWithPath(metric.extractPath(0, end - length), Offset.zero);
    }

    double smooth(double value) {
      final t = value.clamp(0.0, 1.0).toDouble();
      return t * t * (3 - 2 * t);
    }

    final tail = head - span;
    canvas.drawPath(
      segment(tail + span * 0.05, head - span * 0.03),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x72E6A03C)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.9),
    );

    // Sweep from the head toward the tail. The crest fades completely before
    // restarting, rather than dimming or brightening the whole frame at once.
    final cycle = (motion.value * 3) % 1.0;
    final crest = -0.24 + 1.48 * cycle;
    const steps = 64;
    final body = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < steps; i++) {
      final t = (i + 0.5) / steps;
      final fromHead = 1 - t;
      final highlight = smooth(1 - (fromHead - crest).abs() / 0.24);
      final taper = smooth(t / 0.10) * smooth(fromHead / 0.055);
      body
        ..strokeWidth = 0.8 + 2.5 * taper
        ..color = Color.lerp(
          const Color(0xFFDC943B),
          const Color(0xFFFFF1CA),
          highlight,
        )!
            .withOpacity(taper * (0.88 + 0.12 * highlight));
      canvas.drawPath(
        segment(tail + span * i / steps, tail + span * (i + 1) / steps),
        body,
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
