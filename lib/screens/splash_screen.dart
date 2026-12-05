import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_client.dart';
import 'landing_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  // ۱. کنترلر ورود سینمایی (یک‌بار اجرا در لحظه باز شدن)
  late final AnimationController _entranceController;
  late final Animation<double> _entranceScale;
  late final Animation<double> _entranceOpacity;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _textOpacity;

  // ۲. کنترلر تنفس نئونی و شناور (تکرارشونده و لوپ)
  late final AnimationController _pulseController;
  late final Animation<double> _pulseGlow;
  late final Animation<double> _floatingOffset;

  @override
  void initState() {
    super.initState();

    // تنظیمات انیمیشن ورود سینمایی (۱۳۰۰ میلی‌ثانیه)
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    );

    _entranceScale = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOutBack),
      ),
    );

    _entranceOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeIn),
      ),
    );

    // ورود نرم متن‌ها با کمی تاخیر سینمایی
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.55, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.55, 1.0, curve: Curves.easeIn),
      ),
    );

    // تنظیمات انیمیشن نور نئونی و حرکت معلق (لوپ بی‌نهایت)
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _pulseGlow = Tween<double>(begin: 12.0, end: 32.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _floatingOffset = Tween<double>(begin: -4.0, end: 4.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // اجرای ورود سینمایی و سپس شروع چرخه تپش نئونی
    _entranceController.forward().then((_) {
      if (mounted) {
        _pulseController.repeat(reverse: true);
      }
    });

    _initializeApp();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initializeApp() async {
    try {
      await ApiClient.instance.init();
    } catch (_) {}

    // تاخیر ۲۷۰۰ میلی‌ثانیه‌ای برای تکمیل انیمیشن سینمایی
    await Future.delayed(const Duration(milliseconds: 2700));

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 800),
        pageBuilder: (_, __, ___) => const LandingScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19), // رنگ دارک لوکس سرمه‌ای هاتف
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // بخش لوگو با ورود سینمایی + هاله نوری
            AnimatedBuilder(
              animation: Listenable.merge([_entranceController, _pulseController]),
              builder: (context, child) {
                return Opacity(
                  opacity: _entranceOpacity.value,
                  child: Transform.translate(
                    offset: Offset(0, _floatingOffset.value),
                    child: Transform.scale(
                      scale: _entranceScale.value,
                      child: Container(
                        width: 145,
                        height: 145,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF2A46).withOpacity(0.26),
                              blurRadius: _pulseGlow.value,
                              spreadRadius: 2,
                            ),
                            BoxShadow(
                              color: const Color(0xFF00E5FF).withOpacity(0.14),
                              blurRadius: _pulseGlow.value * 1.6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Image.asset(
                            'assets/images/logo_transparent.png',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Center(
                                child: FlutterLogo(size: 80),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 28),

            // بخش متون برند با ظهور آبشاری و لغزش سینمایی
            AnimatedBuilder(
              animation: _entranceController,
              builder: (context, child) {
                return Opacity(
                  opacity: _textOpacity.value,
                  child: SlideTransition(
                    position: _textSlide,
                    child: Column(
                      children: const [
                        Text(
                          'هـاتـف',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'سامانه هوشمند مدیریت مدارس',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 38),

            // خط لودینگ پیشرفته با رنگ امضای برند
            FadeTransition(
              opacity: _textOpacity,
              child: SizedBox(
                width: 160,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: const LinearProgressIndicator(
                    minHeight: 4,
                    backgroundColor: Color(0x1AFFFFFF),
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF2A46)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
