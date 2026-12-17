import 'package:flutter/material.dart';

import '../utils/app_ui_standards.dart';

/// Tells the home tiles when their tab is actually on screen.
class HomeTileVisibility extends InheritedWidget {
  const HomeTileVisibility(
      {super.key, required this.visible, required super.child});

  final bool visible;

  @override
  bool updateShouldNotify(HomeTileVisibility oldWidget) =>
      visible != oldWidget.visible;
}

class HomeEntrance extends StatefulWidget {
  const HomeEntrance({super.key, required this.child, this.tileIndex});

  final Widget child;
  final int? tileIndex;

  @override
  State<HomeEntrance> createState() => _HomeEntranceState();
}

class _HomeEntranceState extends State<HomeEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(vsync: this);
  bool? _wasVisible;
  bool _reduceMotion = false;

  int get _delay => widget.tileIndex == null ? 0 : 150 + widget.tileIndex! * 65;
  int get _duration => widget.tileIndex == null ? 250 : 360;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = widget.tileIndex == null ||
        (context
                .dependOnInheritedWidgetOfExactType<HomeTileVisibility>()
                ?.visible ??
            true);
    _reduceMotion = ReducedMotionHelper.shouldReduceMotion(context);
    final justAppeared = visible && _wasVisible != true;
    _wasVisible = visible;
    if (_reduceMotion || !visible) {
      _entrance.value = 1;
    } else if (justAppeared) {
      _entrance.duration = Duration(milliseconds: _delay + _duration);
      _entrance.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) return widget.child;
    return AnimatedBuilder(
      animation: _entrance,
      child: widget.child,
      builder: (context, child) {
        final elapsed = _entrance.value * (_delay + _duration);
        final fraction = ((elapsed - _delay) / _duration).clamp(0.0, 1.0);
        final eased = Curves.easeOutCubic.transform(fraction.toDouble());
        return Transform.translate(
          offset: Offset(0, widget.tileIndex == null ? 0 : 20 * (1 - eased)),
          child: Opacity(
            opacity: widget.tileIndex == null ? eased : 0.35 + 0.65 * eased,
            child: child,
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
