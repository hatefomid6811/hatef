import 'package:flutter/material.dart';

import '../utils/app_ui_standards.dart';
import 'hatef_motion.dart';

/// نوار پایین برنامهٔ هاتف — نسخهٔ گرافیکی (خط‌کش طلایی).
///
/// پس‌زمینهٔ نوار تصویر `assets/images/gold_navbar.jpg` است و پنج ناحیهٔ
/// لمسی دقیقاً روی پنج بخش تصویر قرار می‌گیرد:
/// از راست به چپ: 0=خانه، 1=خبر فوری، 2=هاتف، 3=داشبورد، 4=پروفایل.
class AppBottomNav extends StatefulWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadUrgentCount = 0,
  });

  static const int itemCount = 5;
  static const int urgentNewsIndex = 1;

  static const double _aspectRatio = 6.140;

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadUrgentCount;

  @override
  State<AppBottomNav> createState() => _AppBottomNavState();
}

class _AppBottomNavState extends State<AppBottomNav> {
  int _centerTap = 0;

  static const List<String> _labels = [
    'خانه',
    'خبر فوری',
    'هاتف',
    'داشبورد',
    'پروفایل',
  ];

  int get _safeIndex {
    final raw = widget.currentIndex;
    if (raw < 0 || raw >= AppBottomNav.itemCount) return 0;
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final height = (width / AppBottomNav._aspectRatio).clamp(60.0, 84.0);
    final reduceMotion = ReducedMotionHelper.shouldReduceMotion(context);

    return Semantics(
      container: true,
      label: 'نوار ناوبری پایین',
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/gold_navbar.jpg',
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) => const ColoredBox(
                color: Color(0xFF17325C),
              ),
            ),
            const Align(
              alignment: Alignment(0, -0.48),
              child: IgnorePointer(child: _CenterGlow()),
            ),
            if (_centerTap > 0 && !reduceMotion)
              Align(
                alignment: const Alignment(0, -0.48),
                child: IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_centerTap),
                    tween: Tween(begin: 0.7, end: 0.0),
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOut,
                    child: const SizedBox(width: 38, height: 38),
                    builder: (context, brightness, child) => DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFD66B).withOpacity(brightness),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Row(
                children: List.generate(AppBottomNav.itemCount, (i) {
                  final selected = i == _safeIndex;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: _labels[i],
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == 2 && !reduceMotion) {
                            setState(() => _centerTap++);
                          }
                          widget.onTap(i);
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (selected)
                              IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.white.withOpacity(0.0),
                                        Colors.white.withOpacity(0.10),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (i == AppBottomNav.urgentNewsIndex &&
                                widget.unreadUrgentCount > 0)
                              Positioned(
                                top: 6,
                                right: 8,
                                child: AttentionPulse(
                                  count: widget.unreadUrgentCount,
                                  child: _badge(context),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = widget.unreadUrgentCount;
    final text = count > 99 ? '99+' : '$count';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      constraints: const BoxConstraints(minWidth: 18),
      decoration: BoxDecoration(
        color: scheme.error,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.surface, width: 1.5),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          color: scheme.onError,
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _CenterGlow extends StatefulWidget {
  const _CenterGlow();

  @override
  State<_CenterGlow> createState() => _CenterGlowState();
}

class _CenterGlowState extends State<_CenterGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ReducedMotionHelper.shouldReduceMotion(context)) {
      _glow.reset();
    } else if (!_glow.isAnimating) {
      _glow.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _glow,
        builder: (context, _) {
          final amount = Curves.easeInOut.transform(_glow.value);
          return DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.amber.withOpacity(0.16)),
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withOpacity(0.12 + 0.16 * amount),
                  blurRadius: 4 + 6 * amount,
                  blurStyle: BlurStyle.outer,
                ),
              ],
            ),
            child: const SizedBox.square(dimension: 36),
          );
        },
      );
}
