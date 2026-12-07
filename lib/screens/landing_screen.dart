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
const Color _kSceneGreen = Color(0xFF016135);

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
    final bottomInset = MediaQuery.of(context).padding.bottom;

    // ارتفاع صحنه با نسبت اصلی تصویر (۱۰۲۴×۵۹۶) در عرض کامل صفحه
    final sceneImgH = size.width * 596 / 1024;
    // نوار سبز پایین که دکمه‌ها روی آن می‌نشینند
    final bandH = 122.0 + bottomInset;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kCream,
        body: Column(
          children: [
            // ۱) سربرگ: ورود به اپلیکیشن
            SafeArea(
              bottom: false,
              child: InkWell(
                onTap: () => _openLoginSheet(context),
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

            // ۲) لوگو، HATEF و شعار — وسط فضای بالایی
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: (size.height * 0.30).clamp(130.0, 260.0),
                      ),
                      child: Image.asset(
                        'assets/images/logo_transparent.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'H A T E F',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: _kGold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'همگام با مدرسه، آگاه در خانه',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _kGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ۳) صحنه مدرسه تمام‌عرض + نوار سبز + سه دکمه نارنجی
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
                        Expanded(
                          child: Container(color: _kSceneGreen),
                        ),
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
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // دکمهٔ مشاهدهٔ دمو — ورود یک‌کلیکی به مدرسهٔ نمایشی
                            const _DemoButton(),
                            const SizedBox(height: 8),
                            Row(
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
                            const SizedBox(width: 8),
                            Expanded(
                              child: _PillButton(
                                label: 'ثبت آگهی',
                                onTap: () => _push(
                                  context,
                                  const AdRegistrationScreen(),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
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
// دکمهٔ «مشاهده دمو» — ورود یک‌کلیکی به محیط نمایشی بدون کد شناسه
// ----------------------------------------------------------------------------
class _DemoButton extends StatefulWidget {
  const _DemoButton();

  @override
  State<_DemoButton> createState() => _DemoButtonState();
}

class _DemoButtonState extends State<_DemoButton> {
  bool _busy = false;

  Future<void> _openDemo() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final apiClient = context.read<ApiClient>();
      final result = await apiClient.demoSession();
      if (!mounted) return;
      final ok = result is Map &&
          (result['access'] ?? result['token'] ?? result['access_token']) != null;
      if (!ok) {
        final message = result is Map
            ? (result['error'] ?? result['detail'] ?? 'ورود به حالت نمایشی ممکن نشد.')
            : 'ورود به حالت نمایشی ممکن نشد.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${message.toString()}\nسرور: ${apiClient.baseUrl}',
            ),
          ),
        );
        return;
      }
      await context.read<ThemeProvider>().loadSchoolSkin('demo');
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _TenantHomeWithOnboarding(
            schoolCode: 'demo',
            child: PersistentShell(apiClient: apiClient),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ارتباط با سرور برقرار نشد: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: _busy ? null : _openDemo,
          child: Ink(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: _kGold, width: 1.8),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: _kGreen,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_circle_outline_rounded,
                            size: 20, color: _kGreen),
                        SizedBox(width: 6),
                        Text(
                          'مشاهده دمو (بدون کد شناسه)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: _kGreen,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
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
  late final TextEditingController _serverController =
      TextEditingController(text: ApiClient.instance.baseUrl);
  bool _showServer = false;
  bool _testing = false;
  String? _serverStatus;
  bool _serverOk = false;
  String? _error;
  bool _busy = false;

  Future<void> _saveServer() async {
    final saved =
        await ApiClient.instance.setServerUrl(_serverController.text);
    if (!mounted) return;
    _serverController.text = saved;
    setState(() {
      _serverStatus = 'ذخیره شد: $saved';
      _serverOk = true;
    });
  }

  Future<void> _testServer() async {
    if (_testing) return;
    setState(() {
      _testing = true;
      _serverStatus = null;
    });
    await _saveServer();
    final ok = await ApiClient.instance.pingServer();
    if (!mounted) return;
    setState(() {
      _testing = false;
      _serverOk = ok;
      _serverStatus = ok
          ? 'اتصال به سرور برقرار است ✅'
          : 'سرور پاسخ نداد ❌ — آدرس و روشن بودن سرور را بررسی کنید.';
    });
  }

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
        _error = 'خطا در برقراری ارتباط با سرور. آدرس سرور را در «تنظیمات سرور» بررسی کنید.';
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
    _serverController.dispose();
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
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => setState(() => _showServer = !_showServer),
              icon: Icon(
                _showServer
                    ? Icons.expand_less_rounded
                    : Icons.dns_outlined,
                size: 18,
                color: const Color(0xFF64748B),
              ),
              label: const Text(
                'تنظیمات سرور',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
            ),
          ),
          if (_showServer) ...[
            TextField(
              controller: _serverController,
              enabled: !_busy && !_testing,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                labelText: 'آدرس سرور',
                hintText: 'http://192.168.1.10:8000',
                helperText: 'مثال: 10.51.103.222  (پورت پیش‌فرض ۸۰۰۰)',
                helperStyle: const TextStyle(fontSize: 11),
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: Color(0xFF0F172A), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: (_busy || _testing) ? null : _testServer,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _testing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('ذخیره و تست اتصال'),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: (_busy || _testing)
                      ? null
                      : () async {
                          final url =
                              await ApiClient.instance.resetServerUrl();
                          if (!mounted) return;
                          setState(() {
                            _serverController.text = url;
                            _serverStatus = 'به مقدار پیش‌فرض بازگشت: $url';
                            _serverOk = true;
                          });
                        },
                  child: const Text('پیش‌فرض'),
                ),
              ],
            ),
            if (_serverStatus != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _serverStatus!,
                  style: TextStyle(
                    fontSize: 12,
                    color: _serverOk
                        ? const Color(0xFF0B5B3B)
                        : const Color(0xFFB91C1C),
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 16),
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
