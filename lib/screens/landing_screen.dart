import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../services/api_client.dart';
import '../utils/school_code_validator.dart';
import '../widgets/persistent_shell.dart';
import '../widgets/school_onboarding_overlay.dart';
import 'login_screen.dart';
import 'marketer_registration_screen.dart';
import 'ad_registration_screen.dart';
import 'subscription_registration_screen.dart';

// ============================================================================
// صفحه ورود (Landing) — تصویر تمام‌صفحه، بدون لوگو در بالای صفحه
// لوگوی هاتف فقط در Splash نمایش داده می‌شود.
// ============================================================================
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  void _openLoginSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: const _LoginFloatingSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ۱) تصویر پس‌زمینه تمام‌صفحه (بدون نوار خالی بالا)
            Image.asset(
              'assets/images/landing_scene.webp',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) => const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFDF7E5), Color(0xFF0B5B3B)],
                  ),
                ),
              ),
            ),

            // ۲) سایه‌ی ملایم پایین برای خوانایی دکمه‌ها
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x00000000),
                    Color(0x00000000),
                    Color(0x66002B1B),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),

            // ۳) محتوا
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 18),
                  const Text(
                    'سامانه هوشمند هاتف',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0B3D2C),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'مدیریت یکپارچه امور آموزشی و تربیتی مدرسه',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF2F5D4B),
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _ActionCard(
                                icon: Icons.workspace_premium_rounded,
                                label: 'ثبت اشتراک',
                                color: const Color(0xFF0B5B3B),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const SubscriptionRegistrationScreen(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _ActionCard(
                                icon: Icons.campaign_rounded,
                                label: 'ثبت آگهی',
                                color: const Color(0xFFEF6C00),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const AdRegistrationScreen(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF050B20),
                              foregroundColor: Colors.white,
                              elevation: 6,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            onPressed: () => _openLoginSheet(context),
                            icon: const Icon(Icons.login_rounded, size: 22),
                            label: const Text(
                              'ورود به سامانه مدرسه',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MarketerRegistrationScreen(),
                            ),
                          ),
                          child: const Text(
                            'ثبت‌نام بازاریابان',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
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

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: Material(
        color: Colors.white,
        elevation: 6,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// شیت ورود با کد شناسه مدرسه
// ============================================================================
class _LoginFloatingSheet extends StatefulWidget {
  const _LoginFloatingSheet();

  @override
  State<_LoginFloatingSheet> createState() => _LoginFloatingSheetState();
}

class _LoginFloatingSheetState extends State<_LoginFloatingSheet> {
  final TextEditingController _codeController = TextEditingController();
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    if (_busy) return;

    final normalizedCode = SchoolCodeValidator.normalize(_codeController.text);

    if (!SchoolCodeValidator.isValid(normalizedCode)) {
      setState(() {
        _error = 'کد شناسه باید شامل ۲ حرف انگلیسی و ۶ رقم باشد (مانند AB123456)';
      });
      return;
    }

    setState(() {
      _error = null;
      _busy = true;
    });

    try {
      final themeProvider = context.read<ThemeProvider>();

      await ApiClient.instance.setTenantId(normalizedCode);
      if (!mounted) return;

      await themeProvider.loadSchoolSkin(normalizedCode);
      if (!mounted) return;

      final apiClient = context.read<ApiClient>();

      Navigator.of(context).pop();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => _TenantHomeWithOnboarding(
            schoolCode: normalizedCode,
            child: PersistentShell(apiClient: apiClient),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در برقراری ارتباط با سرور. لطفاً دوباره تلاش کنید.';
      });
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 25,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'خوش آمدید!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              IconButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Color(0xFF64748B)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'جهت ورود، لطفاً کد شناسه را وارد کنید.',
            style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _codeController,
            enabled: !_busy,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.done,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
            decoration: InputDecoration(
              labelText: 'کد شناسه',
              hintText: 'AB123456',
              errorText: _error,
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFF0F172A), width: 2),
              ),
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF050B20),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'تایید و ورود',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _busy
                ? null
                : () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  },
            child: const Text('ورود با شماره همراه و رمز پیامکی'),
          ),
        ],
      ),
    );
  }
}

class _TenantHomeWithOnboarding extends StatelessWidget {
  const _TenantHomeWithOnboarding({
    required this.child,
    required this.schoolCode,
  });

  final Widget child;
  final String schoolCode;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: SchoolOnboardingOverlay(
            schoolCode: schoolCode,
            onCompleted: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => child),
                (route) => false,
              );
            },
          ),
        ),
      ],
    );
  }
}
