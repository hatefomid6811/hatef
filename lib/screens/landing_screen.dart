import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/orbiting_border_glow.dart';
import 'ad_registration_screen.dart';
import 'login_screen.dart';
import 'marketer_screen.dart';
import 'subscription_registration_screen.dart';

const _cream = Color(0xFFFDF7E5);
const _green = Color(0xFF0B5B3B);
const _gold = Color(0xFFC9A227);
// Match the bottom edge of landing_scene.webp so the lawn has no hard seam.
const _lawn = Color(0xFF016037);

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with SingleTickerProviderStateMixin {
  late final _arrival = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  bool _arrivalStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _arrival.value = 1;
      _arrivalStarted = true;
    } else if (!_arrivalStarted) {
      _arrivalStarted = true;
      _arrival.forward();
    }
  }

  @override
  void dispose() {
    _arrival.dispose();
    super.dispose();
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Widget _enter(int index, Widget child) {
    final progress = _arrival.drive(
      CurveTween(
          curve: Interval(index * .11, .64 + index * .12,
              curve: Curves.easeOutCubic)),
    );
    return FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .19), end: Offset.zero)
            .animate(progress),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          systemNavigationBarColor: _lawn,
          systemNavigationBarDividerColor: _lawn,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: _cream,
          body: LayoutBuilder(
            builder: (context, viewport) {
              final sceneHeight = viewport.maxWidth * 596 / 1024;
              // Fill normal screens; allow scrolling on short screens instead
              // of squashing the school artwork or hiding its buttons.
              final minHeight =
                  safe.top + 68 + 180 + sceneHeight + 118 + safe.bottom;
              return SingleChildScrollView(
                child: SizedBox(
                  height: math.max(viewport.maxHeight, minHeight),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                          child: Center(
                            child: _enter(
                              0,
                              _LandingButton(
                                label: 'ورود به اپلیکیشن',
                                primary: true,
                                onTap: () => _push(const LoginScreen()),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Expanded(child: _LandingBrand()),
                      Image.asset(
                        'assets/images/landing_scene.webp',
                        width: viewport.maxWidth,
                        height: sceneHeight,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                        errorBuilder: (context, error, stackTrace) => Container(
                          height: sceneHeight,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [_cream, _lawn],
                            ),
                          ),
                        ),
                      ),
                      ColoredBox(
                        color: _lawn,
                        child: SafeArea(
                          top: false,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 118),
                            alignment: Alignment.bottomCenter,
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _enter(
                                    1,
                                    _LandingButton(
                                      label: 'ثبت اشتراک',
                                      onTap: () =>
                                          SubscriptionRegistrationScreen.open(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _enter(
                                    2,
                                    _LandingButton(
                                      label: 'ثبت آگهی',
                                      onTap: () => _push(
                                        const AdRegistrationScreen(),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _enter(
                                    3,
                                    _LandingButton(
                                      label: 'همکار',
                                      onTap: () =>
                                          _push(const MarketerScreen()),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LandingBrand extends StatelessWidget {
  const _LandingBrand();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/logo_transparent.png',
                height:
                    (constraints.maxHeight * .62).clamp(0.0, 260.0).toDouble(),
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 8),
              const Text(
                'H A T E F',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3,
                  color: _gold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'همگام با مدرسه، آگاه در خانه',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _green,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LandingButton extends StatefulWidget {
  const _LandingButton({
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  State<_LandingButton> createState() => _LandingButtonState();
}

class _LandingButtonState extends State<_LandingButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final primary = widget.primary;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 120);
    const radius = BorderRadius.all(Radius.circular(30));
    final foreground = primary ? _cream : const Color(0xFF472400);
    final border = primary ? const Color(0xFFD9B752) : const Color(0xFFFFD887);
    return Semantics(
      button: true,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _pressed ? 3 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color:
                  primary ? const Color(0x44042D1D) : const Color(0x66042415),
              blurRadius: _pressed ? 2 : 8,
              offset: Offset(0, _pressed ? 1 : 5),
            ),
          ],
        ),
        child: _withGlow(
          radius,
          Material(
            color: Colors.transparent,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: border, width: 1.4),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: primary
                      ? const [Color(0xFF17744E), Color(0xFF06432E)]
                      : const [Color(0xFFFFBA4D), Color(0xFFF28D08)],
                ),
              ),
              child: InkWell(
                borderRadius: radius,
                onTap: widget.onTap,
                onHighlightChanged: (pressed) {
                  if (mounted && _pressed != pressed) {
                    setState(() => _pressed = pressed);
                  }
                },
                splashColor: Colors.white24,
                highlightColor: Colors.black12,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: primary ? 52 : 48),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: primary ? 18 : 6, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          primary
                              ? Icons.person_outline_rounded
                              : Icons.chevron_left_rounded,
                          color: foreground,
                          size: primary ? 22 : 16,
                        ),
                        SizedBox(width: primary ? 8 : 2),
                        Flexible(
                          child: Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: foreground,
                              fontSize: primary ? 16 : 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _withGlow(BorderRadius radius, Widget surface) {
    return widget.primary
        ? OrbitingBorderGlow(
            borderRadius: radius, softGold: true, child: surface)
        : surface;
  }
}
