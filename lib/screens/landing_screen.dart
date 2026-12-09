import 'package:flutter/material.dart';

import 'ad_registration_screen.dart';
import 'login_screen.dart';
import 'marketer_registration_screen.dart';
import 'subscription_registration_screen.dart';

// ============================================================================
// صفحه ورود (Landing) — نسخهٔ نهایی
// • پس‌زمینه کرم، لوگوی شفاف (بدون کادر مشکی)
// • صحنهٔ مدرسه تمام‌عرض با نسبت اصلی ۱۰۲۴×۵۹۶ + نوار سبز پایین
// • سه دکمهٔ نارنجی کاملاً مجزا: ثبت اشتراک / ثبت آگهی / همکار
// • فقط یک دکمهٔ «ورود به اپلیکیشن» در سربرگ که فرم ورود واقعی (کد مدرسه +
//   موبایل + رمز پیامکی) را باز می‌کند.
// ============================================================================
const Color _kCream = Color(0xFFFDF7E5);
const Color _kGreen = Color(0xFF0B5B3B);
const Color _kGold = Color(0xFFC9A227);
const Color _kOrange = Color(0xFFF5A623);
const Color _kOrangeDeep = Color(0xFFEF8A00);
const Color _kSceneGreen = Color(0xFF016135);

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    // ارتفاع صحنه با نسبت اصلی تصویر (۱۰۲۴×۵۹۶) در عرض کامل صفحه
    final sceneImgH = size.width * 596 / 1024;
    // نوار سبز پایین که دکمه‌ها روی آن می‌نشینند
    final bandH = 118.0 + bottomInset;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kCream,
        body: Column(
          children: [
            // ۱) سربرگ — تنها دکمهٔ ورود
            SafeArea(
              bottom: false,
              child: InkWell(
                onTap: () => _push(context, const LoginScreen()),
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.fromLTRB(14, 8, 14, 4),
                  child: Column(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        size: 28,
                        color: _kGreen,
                      ),
                      SizedBox(height: 2),
                      Text(
                        'ورود به اپلیکیشن',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _kOrangeDeep,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ۲) لوگو + HATEF + شعار — فضای میانی، مقیاس‌پذیر تا بدون سرریز
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final logoMax =
                      (constraints.maxHeight * 0.62).clamp(70.0, 260.0);
                  return Center(
                    child: SingleChildScrollView(
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: logoMax),
                            child: Image.asset(
                              'assets/images/logo_transparent.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'H A T E F',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3,
                              color: _kGold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'همگام با مدرسه، آگاه در خانه',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _kGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // ۳) صحنهٔ مدرسه تمام‌عرض + نوار سبز + سه دکمهٔ مجزا
            SizedBox(
              height: sceneImgH + bandH,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Column(
                      children: [
                        Image.asset(
                          'assets/images/landing_scene.webp',
                          width: size.width,
                          height: sceneImgH,
                          fit: BoxFit.fill,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            height: sceneImgH,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [_kCream, _kSceneGreen],
                              ),
                            ),
                          ),
                        ),
                        const Expanded(child: ColoredBox(color: _kSceneGreen)),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: _PillButton(
                                label: 'ثبت اشتراک',
                                onTap: () => _push(
                                  context,
                                  const SubscriptionRegistrationScreen(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _PillButton(
                                label: 'ثبت آگهی',
                                onTap: () => _push(
                                  context,
                                  const AdRegistrationScreen(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _PillButton(
                                label: 'همکار',
                                onTap: () => _push(
                                  context,
                                  const MarketerRegistrationScreen(),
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
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------------------
// دکمهٔ قرصی‌شکل نارنجی — هر دکمه مستقل، با حاشیهٔ سفید و فاصلهٔ مشخص
// ----------------------------------------------------------------------------
class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_kOrange, _kOrangeDeep],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: Colors.white, width: 1.6),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.chevron_left_rounded,
                  size: 18,
                  color: Colors.white,
                ),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
