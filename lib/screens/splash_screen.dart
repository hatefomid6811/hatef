import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_client.dart';
import 'landing_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _entranceDuration = Duration(milliseconds: 850);
  late final AnimationController _entrance;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(vsync: this, duration: _entranceDuration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) _entrance.value = 1;
    if (_started) return;
    _started = true;
    if (!reduceMotion) _entrance.forward();
    _initializeApp(reduceMotion);
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _initializeApp(bool reduceMotion) async {
    final reveal = Future<void>.delayed(
      reduceMotion ? Duration.zero : _entranceDuration,
    );
    try {
      await ApiClient.init();
    } catch (_) {
      // Keep the existing path to the landing screen if initialization fails.
    }
    await reveal;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => const LandingScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HatefSplashArtwork(animation: _entrance);
  }
}

/// The visual splash, kept separate from application initialization.
class HatefSplashArtwork extends StatelessWidget {
  const HatefSplashArtwork({super.key, required this.animation});

  final Animation<double> animation;
  static const _paper = Color(0xFFF2E6CE);
  static const _titleStyle = TextStyle(
    fontFamily: 'Vazirmatn',
    fontWeight: FontWeight.w700,
    color: Colors.black,
    height: 1.32,
    shadows: [
      Shadow(color: Color(0xAA94652B), offset: Offset(0, 3), blurRadius: 4),
      Shadow(color: Color(0xFFD1AA65), offset: Offset(0, 2.5)),
      Shadow(color: Color(0xFFF7DFAB), offset: Offset(-0.7, 1.5)),
      Shadow(color: Color(0xFFF7DFAB), offset: Offset(0.7, 1.5)),
      Shadow(color: Color(0xFFFFEBC5), offset: Offset(0, 1.1)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: _paper,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _paper,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/splash_chickpea.webp',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final logoWidth = (constraints.maxWidth * .53)
                      .clamp(0.0, 230.0)
                      .toDouble();
                  final compact = constraints.maxHeight < 530;
                  final width = compact
                      ? logoWidth.clamp(0.0, constraints.maxHeight * .34)
                          .toDouble()
                      : logoWidth;
                  final textWidth = constraints.maxWidth - 36;
                  final subtitleSize = textWidth < 330 ? 20.0 : 23.0;
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _LogoReveal(animation: animation, width: width),
                              SizedBox(height: compact ? 8 : 18),
                              Text(
                                'هاتف',
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.center,
                                style: _titleStyle.copyWith(fontSize: compact ? 41 : 50),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'سامانه هوشمند مدیریت مدارس',
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.center,
                                style: _titleStyle.copyWith(fontSize: subtitleSize),
                              ),
                              SizedBox(height: compact ? 16 : 28),
                              Semantics(
                                label: 'در حال آماده‌سازی هاتف',
                                child: SizedBox(
                                  width: 118,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: reduceMotion
                                        ? Container(
                                            height: 3,
                                            color: const Color(0xFF267054),
                                          )
                                        : const LinearProgressIndicator(
                                            minHeight: 3,
                                            backgroundColor: Color(0xFFC6CEAE),
                                            color: Color(0xFF267054),
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoReveal extends StatelessWidget {
  const _LogoReveal({required this.animation, required this.width});

  final Animation<double> animation;
  final double width;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final logo = Image.asset(
      'assets/images/splash_hatef_original.webp',
      width: width,
      height: width * 903 / 719,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    if (reduceMotion) return logo;
    return AnimatedBuilder(
      animation: animation,
      child: logo,
      builder: (context, child) {
        final t = animation.value;
        final entry = Curves.easeOutCubic.transform(
          (t / .62).clamp(0.0, 1.0).toDouble(),
        );
        final sweep = ((t - .32) / .63).clamp(0.0, 1.0).toDouble();
        final center = -.22 + 1.44 * sweep;
        Widget artwork = child!;
        if (sweep > 0 && sweep < 1) {
          artwork = ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment(-1, -.12),
              end: Alignment(1, .12),
              colors: [Color(0x00FFFFFF), Color(0x72FFFFFF), Color(0x00FFFFFF)],
            ).createShader(Rect.fromLTWH(
              bounds.width * (center - .17),
              0,
              bounds.width * .34,
              bounds.height,
            )),
            child: artwork,
          );
        }
        return Transform.scale(
          scale: .9 + .1 * entry,
          child: Opacity(opacity: .52 + .48 * entry, child: artwork),
        );
      },
    );
  }
}
