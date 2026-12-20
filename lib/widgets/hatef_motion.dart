import 'package:flutter/material.dart';

import '../utils/app_ui_standards.dart';

/// Tells the home tiles when their tab is actually on screen.
class HomeTileVisibility extends InheritedWidget {
  const HomeTileVisibility({
    super.key,
    required this.visible,
    this.quickEntrance = false,
    required super.child,
  });

  final bool visible;
  final bool quickEntrance;

  @override
  bool updateShouldNotify(HomeTileVisibility oldWidget) =>
      visible != oldWidget.visible || quickEntrance != oldWidget.quickEntrance;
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
  bool _quickEntrance = false;

  int get _delay => widget.tileIndex == null
      ? 0
      : (_quickEntrance
          ? 20 + widget.tileIndex! * 30
          : 150 + widget.tileIndex! * 65);
  int get _duration =>
      widget.tileIndex == null ? 250 : (_quickEntrance ? 210 : 360);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = widget.tileIndex == null
        ? null
        : context.dependOnInheritedWidgetOfExactType<HomeTileVisibility>();
    final visible = scope?.visible ?? true;
    _reduceMotion = ReducedMotionHelper.shouldReduceMotion(context);
    final justAppeared = visible && _wasVisible != true;
    _wasVisible = visible;
    if (_reduceMotion || !visible) {
      _entrance.value = 1;
    } else if (justAppeared) {
      _quickEntrance = scope?.quickEntrance ?? false;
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

/// Animates only the content beneath the fixed shell chrome.
class ShellBodyTransition extends StatelessWidget {
  const ShellBodyTransition({super.key, required this.child});

  final Widget child;

  static Widget _transition(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: child is IndexedStack
          ? child
          : SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.035),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
    );
  }

  static Widget _fade(Widget child, Animation<double> animation) =>
      FadeTransition(opacity: animation, child: child);

  static Widget _interaction(Widget child, {required bool outgoing}) {
    return ExcludeFocus(
      key: child.key,
      excluding: outgoing,
      child: ExcludeSemantics(
        excluding: outgoing,
        child: IgnorePointer(ignoring: outgoing, child: child),
      ),
    );
  }

  static Widget _layout(Widget? current, List<Widget> outgoing) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (outgoing.isNotEmpty) _interaction(outgoing.last, outgoing: true),
        if (current != null) _interaction(current, outgoing: false),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduce = ReducedMotionHelper.shouldReduceMotion(context);
    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduce ? 120 : 240),
      reverseDuration: Duration(milliseconds: reduce ? 100 : 210),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      transitionBuilder: reduce ? _fade : _transition,
      layoutBuilder: _layout,
      child: child,
    );
  }
}

/// Highlights the urgent icon until the displayed news is acknowledged.
class UrgentIconFlash extends StatefulWidget {
  const UrgentIconFlash({super.key});

  @override
  State<UrgentIconFlash> createState() => _UrgentIconFlashState();
}

class _UrgentIconFlashState extends State<UrgentIconFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ReducedMotionHelper.shouldReduceMotion(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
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
      builder: (context, child) {
        final level = Curves.easeInOut.transform(_controller.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(
                const Color(0x90000000), const Color(0x52FF8B47), level),
            border: Border.all(
              color: const Color(0xFFFFC261).withOpacity(level),
              width: 2,
            ),
          ),
        );
      },
    );
  }
}
