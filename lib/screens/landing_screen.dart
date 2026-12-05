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
// صفحه ورود (Landing) — طرح اصلی: پس‌زمینه کرم، لوگوی شفاف، صحنه مدرسه تمام‌عرض
// و سه دکمه نارنجی مجزا در پایین صفحه.
// ============================================================================
const Color _kCream = Color(0xFFFDF7E5);
const Color _kGreen = Color(0xFF0B5B3B);
const Color _kGold = Color(0xFFC9A227);
const Color _kOrange = Color(0xFFF5A623);
const Color _kOrangeDeep = Color(0xFFEF8A00);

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

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final sceneHeight = (size.height * 0.46).clamp(220.0, 460.0);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kCream,
        body: Stack(
          children: [
            // ۱) صحنه مدرسه — تمام‌عرض با نسبت اصلی تصویر، چسبیده به پایین
            Positioned(
              left: -10,
              right: -10,
              bottom: 0,
              child: Image.asset(
                'assets/images/landing_scene.webp',
                width: double.infinity,
                fit: BoxFit.fitWidth,
                alignment: Alignment.bottomCenter,
                errorBuilder: (context, error, stackTrace) => SizedBox(
                  height: sceneHeight,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFDF7E5), _kGreen],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ۲) محتوای بالای صفحه (لوگو و شعار)
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => _openLoginSheet(context),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Column(
                        children: const [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 30,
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
                  const SizedBox(height: 4),
                  Image.asset(
                    'assets/images/logo_transparent.png',
                    height: (size.height * 0.20).clamp(110.0, 190.0),
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'H A T E F',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      color: _kGold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'همگام با مدرسه، آگاه در خانه',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _kGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ۳) سه دکمه نارنجی مجزا در پایین صفحه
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
    );
  }
}

// ----------------------------------------------------------------------------
// دکمه قرصی‌شکل نارنجی (هر دکمه مستقل و مجزا)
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
