import 'package:flutter/material.dart';

import '../utils/app_ui_standards.dart';

/// Plays once when this part of the home layout is mounted.
class HomeEntrance extends StatelessWidget {
  const HomeEntrance({super.key, required this.child, this.tileIndex});

  final Widget child;
  final int? tileIndex;

  @override
  Widget build(BuildContext context) {
    final index = tileIndex;
    final reduceMotion = ReducedMotionHelper.shouldReduceMotion(context);
    final delay = index == null || reduceMotion ? 0 : index * 50;
    final duration = reduceMotion ? 140 : 250;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: delay + duration),
      child: child,
      builder: (context, progress, child) {
        final elapsed = progress * (delay + duration);
        final fraction = ((elapsed - delay) / duration).clamp(0.0, 1.0);
        final eased = Curves.easeOutCubic.transform(fraction.toDouble());
        return IgnorePointer(
          ignoring: eased == 0,
          child: Opacity(
            opacity: eased,
            child: Transform.translate(
              offset: Offset(
                  0, index == null || reduceMotion ? 0 : 10 * (1 - eased)),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Brief attention cue only on arrival/increase, not on every UI rebuild.
class AttentionPulse extends StatefulWidget {
  const AttentionPulse({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  State<AttentionPulse> createState() => _AttentionPulseState();
}

class _AttentionPulseState extends State<AttentionPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _reduce = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = ReducedMotionHelper.shouldReduceMotion(context);
    if (!_initialized && widget.count > 0 && !_reduce) {
      _controller.forward(from: 0);
    }
    _initialized = true;
    if (_reduce) _controller.reset();
  }

  @override
  void didUpdateWidget(covariant AttentionPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count <= 0) {
      _controller.reset();
    } else if (!_reduce && widget.count > oldWidget.count) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final phase = (_controller.value * 2) % 1.0;
        final peak = Curves.easeInOut.transform(1 - (2 * phase - 1).abs());
        return Transform.scale(scale: 1 + 0.13 * peak, child: child);
      },
    );
  }
}
