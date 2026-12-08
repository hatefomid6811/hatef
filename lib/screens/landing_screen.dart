import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../services/api_client.dart';
import '../utils/school_code_validator.dart';
import 'login_screen.dart';
import 'marketer_registration_screen.dart';
import 'screen_registration_subscription.dart';
import '../widgets/persistent_shell.dart';
import '../widgets/school_onboarding_overlay.dart';

// ============================================================================
// Landing Screen (Welcome Screen with Auto-slider & Login Sheet)
// ============================================================================
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  static const _slideDuration = Duration(seconds: 4);
  static const _animateDuration = Duration(milliseconds: 500);

  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;

  static const List<({String title, String subtitle})> _promoSlides = [
    (
      title: 'خدمات یکپارچه آموزشی',
      subtitle: 'دسترسی سریع و آسان به برنامه‌های درسی، تکالیف و کارنامه آنلاین دانش‌آموز',
    ),
    (
      title: 'پرونده الکترونیک و انضباطی',
      subtitle: 'گزارش‌های پیشرفت تحصیلی، حضور و غیاب لحظه‌ای و ارتباط مستقیم با اولیاء',
    ),
    (
      title: 'ارتباط هوشمند با مدرسه',
      subtitle: 'دریافت اطلاعیه‌ها، بخشنامه‌ها و شرکت در نظرسنجی‌ها و رویدادهای مدرسه',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startAutoSlider();
  }

  void _startAutoSlider() {
    _timer = Timer.periodic(_slideDuration, (_) {
      if (!mounted) return;
      _goToPage((_currentPage + 1) % _promoSlides.length);
    });
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: _animateDuration,
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _openLoginScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _openLoginSheet() {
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
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF1E6FD9),
                Color(0xFF2563EB),
                Color(0xFF3B82F6),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 32),
                const Text(
                  'سامانه هوشمند هاتف',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'مدیریت یکپارچه امور آموزشی و تربیتی مدرسه',
                  style: TextStyle(fontSize: 14, color: Colors.white70),
                ),
                const SizedBox(height: 24),

                _buildIndicators(),
                Expanded(child: _buildSlides()),
                _buildActionRow(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_promoSlides.length, (index) {
        final isActive = _currentPage == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 4,
          width: isActive ? 32 : 12,
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.white.withOpacity(0.4),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  Widget _buildSlides() {
    return PageView.builder(
      controller: _pageController,
      itemCount: _promoSlides.length,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, index) {
        final slide = _promoSlides[index];
        return Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.school_rounded,
                  size: 72,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                slide.subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white70,
                  height: 1.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: Row(
        children: [
          Expanded(
            child: _buildActionButton(
              icon: Icons.login_rounded,
              label: 'Login / ورود',
              onPressed: _openLoginScreen,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildActionButton(
              icon: Icons.person_add_alt_1_rounded,
              label: 'Marketer Registration / ثبت نام بازاریابان',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MarketerRegistrationScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildActionButton(
              icon: Icons.school_rounded,
              label: 'Subscription / ثبت‌نام اشتراک یا مدارس',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ScreenRegistrationSubscription(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 88,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1E6FD9),
          elevation: 4,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Floating Login Sheet (Digipay Style Popup)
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
        _error = SchoolCodeValidator.errorText;
      });
      return;
    }

    setState(() {
      _error = null;
      _busy = true;
    });

    try {
      final themeProvider = context.read<ThemeProvider>();

      await ApiClient.setTenantId(normalizedCode);
      if (!mounted) return;

      await themeProvider.loadSchoolSkin(normalizedCode);
      if (!mounted) return;

      final apiClient = context.read<ApiClientInstance>();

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
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.done,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
            decoration: InputDecoration(
              labelText: 'کد شناسه',
              hintText: '08000001',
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
