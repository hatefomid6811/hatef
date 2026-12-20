import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/app_ui_standards.dart';

/// Paints a traveling electric glint with a compact halo on a rounded frame.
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
    final phase = 2 * math.pi * motion.value;
    final center = motion.value * length;
    final span = math.min(length * 0.23, softGold ? 58.0 : 76.0) *
        (1 + 0.10 * math.sin(2 * phase));
    final shimmer = 0.94 + 0.04 * math.sin(3 * phase + 0.7);

    // Sample along the frame, not across it, so the spark hugs the corners.
    Offset point(double t, double normalOffset) {
      final tangent = metric.getTangentForOffset(
        (center + (t - 0.70) * span) % length,
      )!;
      return tangent.position +
          Offset(-tangent.vector.dy, tangent.vector.dx) * normalOffset;
    }

    double zigzag(double t) {
      final wave = math.sin(2 * math.pi * (5.5 * t) - 4 * phase);
      final detail = math.sin(2 * math.pi * (9.5 * t) + 3 * phase);
      return (1.05 * wave + 0.44 * detail) * math.sin(math.pi * t);
    }

    const steps = 28;
    final points = List.generate(steps + 1, (i) {
      final t = i / steps;
      return point(t, zigzag(t));
    });
    final halo = Path()..moveTo(points[9].dx, points[9].dy);
    for (var i = 10; i <= 26; i++) {
      halo.lineTo(points[i].dx, points[i].dy);
    }
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 4.0
      ..color = const Color(0xFFE4A34C).withOpacity(0.37 * shimmer)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.1);
    canvas.drawPath(halo, glowPaint);
    glowPaint
      ..strokeWidth = 2.5
      ..color = const Color(0xFFFFD38A).withOpacity(0.45 * shimmer)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.85);
    canvas.drawPath(halo, glowPaint);

    final line = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < steps; i++) {
      final t = (i + 0.5) / steps;
      final ramp = t < 0.70 ? t / 0.70 : (1 - t) / 0.30;
      final brightness = ramp * ramp * (3 - 2 * ramp);
      line
        ..strokeWidth = 0.55 + 0.95 * brightness
        ..color = Color.lerp(
          const Color(0xFFE0A65D),
          const Color(0xFFFFFCF2),
          brightness,
        )!
            .withOpacity(brightness * shimmer);
      canvas.drawLine(points[i], points[i + 1], line);
    }

    // Two tiny offshoots bend with the current; no random flashes.
    void branch(double start, double bend) {
      var previous = point(start, zigzag(start));
      for (var i = 1; i <= 4; i++) {
        final q = i / 4;
        final t = start + 0.17 * q;
        final spread = bend * q * (0.83 + 0.17 * math.sin(3 * phase));
        final current = point(t, zigzag(t) * (1 - 0.55 * q) + spread);
        line
          ..strokeWidth = 0.75 - 0.35 * q
          ..color =
              const Color(0xFFFFE2AE).withOpacity((0.58 - 0.48 * q) * shimmer);
        canvas.drawLine(previous, current, line);
        previous = current;
      }
    }

    branch(0.46, -3.0);
    branch(0.65, 2.6);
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
