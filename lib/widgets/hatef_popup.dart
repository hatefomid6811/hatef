import 'package:flutter/material.dart';

import '../utils/app_ui_standards.dart';

/// Shared transition; callers retain control of dismissal and dialog content.
Future<T?> showHatefPopup<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required bool barrierDismissible,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push<T>(_HatefPopupRoute<T>(
    reduce: ReducedMotionHelper.shouldReduceMotion(context),
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    pageBuilder: (context, _, __) => themes.wrap(
      SafeArea(child: Builder(builder: builder)),
    ),
  ));
}

class _HatefPopupRoute<T> extends RawDialogRoute<T> {
  _HatefPopupRoute({
    required this.reduce,
    required super.barrierDismissible,
    required super.barrierLabel,
    required super.pageBuilder,
  }) : super(
          transitionDuration: Duration(milliseconds: reduce ? 140 : 275),
          barrierColor: const Color(0x99000000),
        );

  final bool reduce;

  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: reduce ? 120 : 175);

  @override
  Curve get barrierCurve =>
      reduce ? Curves.easeOut : const Interval(0, 200 / 275);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final value = animation.value;
        final exiting = animation.status == AnimationStatus.reverse;
        final opacity =
            (exiting ? Curves.easeOut : Curves.easeOutCubic).transform(value);
        final scale = exiting
            ? 0.94 + 0.06 * Curves.easeOut.transform(value)
            : 0.85 + 0.15 * Curves.easeOutBack.transform(value);
        return Opacity(
          opacity: opacity,
          child: reduce ? child : Transform.scale(scale: scale, child: child),
        );
      },
    );
  }
}
