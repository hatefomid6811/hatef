import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'subscription_registration_screen.dart';
import 'marketer_registration_screen.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // 1. پس‌زمینه گرافیکی مدرسه
          Positioned.fill(
            child: Image.asset(
              'assets/images/landing_bg.webp', // تصویری که پس‌زمینه مدرسه شماست
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),

          // 2. محتوای اصلی با قابلیت اسکرول برای جلوگیری از سرریز در صفحه‌نمایش‌های کوچک
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // دکمه ورود به اپلیکیشن در بالای صفحه
                  Align(
                    alignment: Alignment.topCenter,
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      },
                      icon: const Icon(Icons.person_outline, color: Color(0xFF1B5E20)),
                      label: const Text(
                        'ورود به اپلیکیشن',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        backgroundColor: Colors.white.withOpacity(0.85),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: size.height * 0.04),

                  // لوگوی هاتف
                  Center(
                    child: Image.asset(
                      'assets/images/logo.webp',
                      height: 110,
                      errorBuilder: (context, error, stackTrace) => const Text(
                        'هاتف',
                        style: TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // شعار
                  const Text(
                    'همگام با مدرسه، آگاه در خانه',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1B5E20),
                    ),
                  ),

                  // فضای خالی برای نمایش بخش پایینی تصویر پس‌زمینه
                  SizedBox(height: size.height * 0.32),
                ],
              ),
            ),
          ),

          // 3. دکمه‌های نارنجی پایینی (ثابت و کاملاً تعاملی)
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // دکمه همکار
                Expanded(
                  child: _buildActionBtn(
                    label: 'همکار',
                    icon: Icons.arrow_back_ios_rounded,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const MarketerRegistrationScreen()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                // دکمه ثبت آگهی
                Expanded(
                  child: _buildActionBtn(
                    label: 'ثبت آگهی',
                    icon: Icons.arrow_back_ios_rounded,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SubscriptionRegistrationScreen(initialKind: SubscriptionRegistrationKind.advertisement)),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                // دکمه ثبت اشتراک
                Expanded(
                  child: _buildActionBtn(
                    label: 'ثبت اشتراک',
                    icon: Icons.arrow_back_ios_rounded,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SubscriptionRegistrationScreen()),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFFF9800), // رنگ نارنجی دلخواه
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        elevation: 4,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
