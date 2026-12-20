// ==============================================================================
// صفحه همکار (بازاریاب) هاتف — پنل کامل با اتصال واقعی به API
// مسیر در پروژه: hatef_mobile/lib/screens/marketer_screen.dart
//
// ساختار:
//   ۱) مودال اجباری ثبت‌نام در نخستین ورود (بدون امکان بستن)
//   ۲) چهار پنل بازشو:
//      الف) شناسنامه اداری
//      ب) عملکرد ماه (نمودار روند روزانه + فهرست مدارس فعال)
//      ج) پرونده مالی صادرات (حساب، کارت، شبا، مانده قابل برداشت)
//      د) اسناد و قرارداد (متن قرارداد + PDF + آپلود مدارک)
// ==============================================================================

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/marketer_api.dart';
import '../utils/iran_provinces.dart';

// ------------------------------------------------------------------------------
// ابزارهای کوچک
// ------------------------------------------------------------------------------
const List<String> _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

String fa(Object? value) {
  if (value == null) return '—';
  final s = value.toString();
  final sb = StringBuffer();
  for (final ch in s.split('')) {
    final i = '0123456789'.indexOf(ch);
    sb.write(i >= 0 ? _faDigits[i] : ch);
  }
  return sb.toString();
}

String moneyFa(num? value) {
  if (value == null) return '۰ ریال';
  final n = value.toInt();
  final s = n.abs().toString();
  final sb = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) sb.write(',');
    sb.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}${fa(sb.toString())} ریال';
}

String maskCard(String? card) {
  if (card == null || card.length != 16) return '—';
  return '${fa(card.substring(0, 4))} - ${fa(card.substring(4, 8))} - '
      '${fa(card.substring(8, 12))} - ${fa(card.substring(12))}';
}

bool isValidNationalId(String value) {
  if (value.length != 10 || int.tryParse(value) == null) return false;
  if (RegExp(r'^(\d)\1{9}$').hasMatch(value)) return false;
  final check = int.parse(value[9]);
  var sum = 0;
  for (var i = 0; i < 9; i++) {
    sum += int.parse(value[i]) * (10 - i);
  }
  final r = sum % 11;
  return (r < 2 && check == r) || (r >= 2 && check == 11 - r);
}

String _asciiDigits(String value) => value.replaceAllMapped(
      RegExp(r'[۰-۹٠-٩]'),
      (match) => ((match[0]!.codeUnitAt(0) - (match[0]!.codeUnitAt(0) >= 0x06F0 ? 0x06F0 : 0x0660))).toString(),
    );

final _normalizeDigits = TextInputFormatter.withFunction((_, value) =>
    value.copyWith(text: _asciiDigits(value.text)));

bool _isSaderatCard(String value) {
  if (!RegExp(r'^603769[0-9]{10}$').hasMatch(value)) return false;
  var sum = 0;
  for (var i = 0; i < value.length; i++) {
    final n = int.parse(value[i]) * (i.isEven ? 2 : 1);
    sum += n > 9 ? n - 9 : n;
  }
  return sum % 10 == 0;
}

// ==============================================================================
// صفحه اصلی همکار
// ==============================================================================
class MarketerScreen extends StatefulWidget {
  const MarketerScreen({super.key});

  @override
  State<MarketerScreen> createState() => _MarketerScreenState();
}

class _MarketerScreenState extends State<MarketerScreen> {
  bool _booting = true;
  bool _needsRegistration = false;
  String? _bootError;

  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _performance;
  Map<String, dynamic>? _finance;
  Map<String, dynamic>? _contract;
  List<dynamic> _documents = const [];

  bool _loadingPanels = false;
  bool _panelLoadFailed = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _openRegistration() async {
    final profile = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 760),
            child: _MandatoryRegistrationForm(
              onRegistered: (profile) => Navigator.of(dialogContext).pop(profile),
            ),
          ),
        ),
      ),
    );
    if (!mounted || profile == null) return;
    setState(() {
      _profile = profile;
      _needsRegistration = false;
    });
    await _loadPanels();
  }

  Future<void> _boot() async {
    setState(() {
      _booting = true;
      _bootError = null;
    });
    try {
      final hasToken = await MarketerApi.hasToken();
      if (!hasToken) {
        if (!mounted) return;
        setState(() {
          _needsRegistration = true;
          _booting = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _needsRegistration) _openRegistration();
        });
        return;
      }
      final profile = await MarketerApi.profile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _needsRegistration = false;
        _booting = false;
      });
      await _loadPanels();
    } on MarketerApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _booting = false;
        _bootError = e.statusCode == 401
            ? 'دسترسی به پرونده تأیید نشد. برای بازیابی دسترسی با پشتیبانی تماس بگیرید.'
            : e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _booting = false;
        _bootError = 'خطا در برقراری ارتباط با سرور. اتصال اینترنت را بررسی کنید.';
      });
    }
  }

  Future<void> _loadPanels() async {
    if (_loadingPanels) return;
    setState(() {
      _loadingPanels = true;
      _panelLoadFailed = false;
    });
    Future<T?> load<T>(Future<T> Function() request) async {
      try {
        return await request();
      } catch (_) {
        return null;
      }
    }

    final results = await Future.wait<Object?>([
      load(MarketerApi.performance),
      load(MarketerApi.finance),
      load(MarketerApi.contract),
      load(MarketerApi.documents),
    ]);
    if (!mounted) return;
    setState(() {
      _performance = results[0] as Map<String, dynamic>?;
      _finance = results[1] as Map<String, dynamic>?;
      _contract = results[2] as Map<String, dynamic>?;
      _documents = (results[3] as List<dynamic>?) ?? const [];
      _panelLoadFailed = results.any((result) => result == null);
      _loadingPanels = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('پنل همکار'),
          centerTitle: true,
          actions: [
            if (_profile != null)
              IconButton(
                tooltip: 'به‌روزرسانی',
                onPressed: _loadPanels,
                icon: const Icon(Icons.refresh_rounded),
              ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_booting) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_needsRegistration) {
      return const Center(child: Text('برای ورود، پروندهٔ همکاری را تکمیل کنید.'));
    }

    if (_profile == null) {
      return _ErrorState(message: _bootError ?? 'اطلاعات همکار یافت نشد.', onRetry: _boot);
    }

    return RefreshIndicator(
      onRefresh: _loadPanels,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
        children: [
          _buildHeaderCard(),
          if (_panelLoadFailed)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('بخشی از اطلاعات دریافت نشد. صفحه را به‌روزرسانی کنید.'),
            ),
          const SizedBox(height: 12),
          _PanelCard(
            letter: 'الف',
            title: 'شناسنامه اداری',
            icon: Icons.badge_rounded,
            color: const Color(0xFF1E6FD9),
            child: _IdentityPanel(profile: _profile!),
          ),
          const SizedBox(height: 10),
          _PanelCard(
            letter: 'ب',
            title: 'عملکرد ماه',
            icon: Icons.insights_rounded,
            color: const Color(0xFF0F766E),
            child: _PerformancePanel(
              data: _performance,
              loading: _loadingPanels,
            ),
          ),
          const SizedBox(height: 10),
          _PanelCard(
            letter: 'ج',
            title: 'پرونده مالی صادرات',
            icon: Icons.account_balance_rounded,
            color: const Color(0xFFB45309),
            child: _FinancePanel(
              data: _finance,
              loading: _loadingPanels,
              onSaved: (updated) => setState(() => _finance = updated),
            ),
          ),
          const SizedBox(height: 10),
          _PanelCard(
            letter: 'د',
            title: 'اسناد و قرارداد',
            icon: Icons.folder_copy_rounded,
            color: const Color(0xFF7C3AED),
            child: _DocumentsPanel(
              contract: _contract,
              documents: _documents,
              loading: _loadingPanels,
              onUploaded: _loadPanels,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    final p = _profile!;
    final name = (p['full_name'] ?? '').toString().trim();
    final status = (p['status'] ?? 'pending').toString();
    final statusLabel = switch (status) {
      'approved' => 'تأیید شده',
      'rejected' => 'رد شده',
      _ => 'در انتظار بررسی',
    };
    final statusColor = switch (status) {
      'approved' => const Color(0xFF15803D),
      'rejected' => const Color(0xFFB91C1C),
      _ => const Color(0xFFB45309),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF1E6FD9), Color(0xFF2563EB)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E6FD9).withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white24,
                child: Icon(Icons.person_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'همکار هاتف' : name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'کد پرسنلی: ${fa(p['personnel_code'])}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeaderChip(
                  icon: Icons.location_city_rounded,
                  label: 'استان',
                  value: (p['province_name'] ?? '').toString().isEmpty
                      ? '—'
                      : p['province_name'].toString(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _HeaderChip(
                  icon: Icons.share_rounded,
                  label: 'کد معرف',
                  value: fa(p['referral_code']),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: Colors.white60, fontSize: 10)),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==============================================================================
// کارت پنل بازشو
// ==============================================================================
class _PanelCard extends StatelessWidget {
  const _PanelCard({
    required this.letter,
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String letter;
  final String title;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: color.withOpacity(0.12),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  letter,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          children: [child],
        ),
      ),
    );
  }
}

// ==============================================================================
// پنل الف — شناسنامه اداری
// ==============================================================================
class _IdentityPanel extends StatelessWidget {
  const _IdentityPanel({required this.profile});

  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('نام', (profile['first_name'] ?? '').toString()),
      ('نام خانوادگی', (profile['last_name'] ?? '').toString()),
      ('کد ملی', fa(profile['national_id'])),
      ('تاریخ تولد', fa(profile['birth_date'])),
      ('تلفن اول', fa(profile['mobile'])),
      ('تلفن دوم', fa(profile['secondary_mobile'])),
      ('استان', (profile['province_name'] ?? '').toString()),
      ('شهر', (profile['city'] ?? '').toString()),
      ('نشانی', (profile['address'] ?? '').toString()),
      ('کد پرسنلی', fa(profile['personnel_code'])),
    ];

    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    row.$1,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    row.$2.isEmpty ? '—' : row.$2,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF1E6FD9).withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'کد پرسنلی پنج‌رقمی (دو رقم استان + سه رقم شمارنده استانی) توسط سامانه صادر شده و قابل ویرایش نیست.',
            style: TextStyle(fontSize: 11, height: 1.6),
          ),
        ),
      ],
    );
  }
}

// ==============================================================================
// پنل ب — عملکرد ماه
// ==============================================================================
class _PerformancePanel extends StatelessWidget {
  const _PerformancePanel({required this.data, required this.loading});

  final Map<String, dynamic>? data;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading && data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (data == null) {
      return const Text('اطلاعات عملکرد در دسترس نیست.', style: TextStyle(fontSize: 12));
    }

    final total = (data!['total_schools'] as num?)?.toInt() ?? 0;
    final schools = (data!['schools'] as List?) ?? const [];
    final trend = (data!['daily_trend'] as List?) ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _StatBox(
                label: 'مدارس یکتای ماه',
                value: fa(total),
                color: const Color(0xFF0F766E),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatBox(
                label: 'دوره',
                value: (data!['month_label'] ?? '—').toString(),
                color: const Color(0xFF1E6FD9),
                small: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'روند روزانه معرفی مدارس',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 130,
          child: trend.isEmpty
              ? const Center(child: Text('داده‌ای برای نمایش نیست.', style: TextStyle(fontSize: 11)))
              : CustomPaint(
                  painter: _TrendChartPainter(
                    points: [
                      for (final e in trend)
                        ((e as Map)['count'] as num?)?.toInt() ?? 0,
                    ],
                    color: const Color(0xFF0F766E),
                    gridColor: Theme.of(context).dividerColor,
                  ),
                  size: Size.infinite,
                ),
        ),
        const SizedBox(height: 14),
        const Text(
          'مدارس معرفی‌شده در این ماه',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        if (schools.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).dividerColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'در ماه جاری مدرسه‌ای ثبت نشده است.',
              style: TextStyle(fontSize: 12),
            ),
          )
        else
          for (final s in schools)
            Builder(
              builder: (context) {
                final m = s as Map;
                final active = m['is_active'] == true;
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Theme.of(context).dividerColor.withOpacity(0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        active
                            ? Icons.check_circle_rounded
                            : Icons.pause_circle_filled_rounded,
                        size: 18,
                        color: active
                            ? const Color(0xFF15803D)
                            : const Color(0xFFB45309),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (m['school_name'] ?? '').toString().isEmpty
                                  ? 'کد شناسه: ${fa(m['school_code'])}'
                                  : m['school_name'].toString(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'کد شناسه: ${fa(m['school_code'])}',
                              style: TextStyle(
                                fontSize: 10,
                                color: Theme.of(context).hintColor,
                              ),
                            ),
                            Text(
                              'تاریخ معرفی: ${fa(m['introduced_date_jalali'] ?? m['introduced_at']?.toString().split('T').first)}',
                              style: TextStyle(fontSize: 10, color: Theme.of(context).hintColor),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        active ? 'فعال' : 'غیرفعال',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: active
                              ? const Color(0xFF15803D)
                              : const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.color,
    this.small = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: color)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: small ? 13 : 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  _TrendChartPainter({
    required this.points,
    required this.color,
    required this.gridColor,
  });

  final List<int> points;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final maxValue = points.reduce((a, b) => a > b ? a : b);
    final top = maxValue == 0 ? 1 : maxValue;

    final gridPaint = Paint()
      ..color = gridColor.withOpacity(0.4)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final barWidth = size.width / (points.length * 1.6);
    final gap = (size.width - barWidth * points.length) / (points.length + 1);
    final paint = Paint()..color = color;

    for (var i = 0; i < points.length; i++) {
      final h = (points[i] / top) * (size.height - 8);
      final left = gap + i * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, size.height - h, barWidth, h <= 0 ? 1.5 : h),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, paint..color = color.withOpacity(points[i] == 0 ? 0.18 : 0.85));
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}

// ==============================================================================
// پنل ج — پرونده مالی صادرات
// ==============================================================================
class _FinancePanel extends StatefulWidget {
  const _FinancePanel({
    required this.data,
    required this.loading,
    required this.onSaved,
  });

  final Map<String, dynamic>? data;
  final bool loading;
  final ValueChanged<Map<String, dynamic>> onSaved;

  @override
  State<_FinancePanel> createState() => _FinancePanelState();
}

class _FinancePanelState extends State<_FinancePanel> {
  final _formKey = GlobalKey<FormState>();
  final _accountController = TextEditingController();
  final _cardController = TextEditingController();

  bool _saving = false;
  bool _initialized = false;

  @override
  void didUpdateWidget(covariant _FinancePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  void _sync() {
    final d = widget.data;
    if (d == null || _initialized) return;
    _accountController.text = (d['bank_account'] ?? '').toString();
    _cardController.text = (d['card_number'] ?? '').toString();
    _initialized = true;
  }

  @override
  void dispose() {
    _accountController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = await MarketerApi.updateFinance(
        bankAccount: _accountController.text.trim(),
        cardNumber: _cardController.text.trim(),
      );
      widget.onSaved(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اطلاعات حساب با موفقیت ذخیره شد.')),
      );
    } on MarketerApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ذخیره اطلاعات حساب انجام نشد.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.loading && widget.data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final d = widget.data;
    if (d == null) return const Text('اطلاعات مالی در دسترس نیست. صفحه را به‌روزرسانی کنید.');
    final withdrawable = (d['withdrawable'] as num?)?.toInt() ?? 0;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFB45309), Color(0xFFD97706)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مانده قابل برداشت — ${fa(d['month_label'])}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(height: 6),
                Text(
                  moneyFa(withdrawable),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'تأییدشده: ${moneyFa((d['approved_commission'] as num?)?.toInt() ?? 0)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'تسویه‌شده: ${moneyFa((d['settled_commission'] as num?)?.toInt() ?? 0)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'شماره کارت ثبت‌شده: ${maskCard(d['card_number']?.toString())}',
            style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
          ),
          const SizedBox(height: 12),
          const Text(
            'اطلاعات حساب بانک صادرات',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _FinanceField(
            controller: _accountController,
            label: 'شماره حساب صادرات',
            hint: '۱۰ تا ۲۰ رقم',
            maxLength: 20,
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              if (!RegExp(r'^\d{10,20}$').hasMatch(t)) {
                return 'شماره حساب باید ۱۰ تا ۲۰ رقم باشد.';
              }
              return null;
            },
          ),
          _FinanceField(
            controller: _cardController,
            label: 'شماره کارت صادرات',
            hint: '۱۶ رقم',
            maxLength: 16,
            validator: (v) {
              final t = (v ?? '').trim();
              if (t.isEmpty) return null;
              if (!_isSaderatCard(t)) {
                return 'شماره کارت ۱۶ رقمی معتبر بانک صادرات را وارد کنید.';
              }
              return null;
            },
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_rounded, size: 18),
              label: Text(_saving ? 'در حال ذخیره...' : 'ذخیره اطلاعات حساب'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB45309),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinanceField extends StatelessWidget {
  const _FinanceField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.maxLength,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final int maxLength;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [
          _normalizeDigits,
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(maxLength),
        ],
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          isDense: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

// ==============================================================================
// پنل د — اسناد و قرارداد
// ==============================================================================
class _DocumentsPanel extends StatefulWidget {
  const _DocumentsPanel({
    required this.contract,
    required this.documents,
    required this.loading,
    required this.onUploaded,
  });

  final Map<String, dynamic>? contract;
  final List<dynamic> documents;
  final bool loading;
  final Future<void> Function() onUploaded;

  @override
  State<_DocumentsPanel> createState() => _DocumentsPanelState();
}

class _DocumentsPanelState extends State<_DocumentsPanel> {
  bool _uploading = false;

  Future<void> _pickAndUpload() async {
    if (_uploading) return;

    var draftTitle = '';
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('عنوان سند', style: TextStyle(fontSize: 15)),
        content: TextField(
          onChanged: (value) => draftTitle = value,
          maxLength: 120,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'مثال: تصویر کارت ملی',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () {
              final t = draftTitle.trim();
              if (t.length < 3) return;
              Navigator.pop(ctx, t);
            },
            child: const Text('ادامه'),
          ),
        ],
      ),
    );
    if (!mounted || title == null || title.isEmpty) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (!mounted || result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.path == null) return;
    if (file.size > 10 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حجم مدرک نباید بیشتر از ۱۰ مگابایت باشد.')),
      );
      return;
    }

    setState(() => _uploading = true);
    try {
      await MarketerApi.uploadDocument(
        title: title,
        filePath: file.path!,
        fileName: file.name,
      );
      await widget.onUploaded();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سند با موفقیت ارسال شد و در انتظار بررسی است.')),
      );
    } on MarketerApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ارسال سند انجام نشد. دوباره تلاش کنید.')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _openPdf(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || !uri.hasAuthority) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('باز کردن فایل PDF ممکن نشد.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contract = widget.contract ?? const <String, dynamic>{};
    final body = (contract['body_text'] ?? '').toString();
    final pdfUrl = (contract['pdf_url'] ?? '').toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.description_rounded, size: 18, color: Color(0xFF7C3AED)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                (contract['title'] ?? 'قرارداد همکاری با سامانه هاتف').toString(),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              'نسخه ${fa(contract['version'] ?? '1.0')}',
              style: TextStyle(fontSize: 10, color: Theme.of(context).hintColor),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (body.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).dividerColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SingleChildScrollView(
              child: Text(
                body,
                style: const TextStyle(fontSize: 11.5, height: 1.9),
              ),
            ),
          ),
        const SizedBox(height: 8),
        if (pdfUrl.isNotEmpty)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _openPdf(pdfUrl),
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
              label: const Text('دریافت فایل PDF قرارداد'),
            ),
          ),
        const Divider(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text(
                'اسناد شخصی',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: _uploading ? null : _pickAndUpload,
              icon: _uploading
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file_rounded, size: 18),
              label: Text(_uploading ? 'در حال ارسال...' : 'افزودن سند'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (widget.loading && widget.documents.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (widget.documents.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).dividerColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'هنوز سندی ارسال نشده است. مدارک هویتی و بانکی خود را بارگذاری کنید.',
              style: TextStyle(fontSize: 11.5, height: 1.6),
            ),
          )
        else
          for (final doc in widget.documents)
            Builder(
              builder: (context) {
                final m = doc as Map;
                final status = (m['status'] ?? 'pending').toString();
                final (label, color) = switch (status) {
                  'approved' => ('تأیید شده', const Color(0xFF15803D)),
                  'rejected' => ('رد شده', const Color(0xFFB91C1C)),
                  _ => ('در انتظار بررسی', const Color(0xFFB45309)),
                };
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Theme.of(context).dividerColor.withOpacity(0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.insert_drive_file_rounded, size: 18, color: color),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (m['title'] ?? '').toString(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if ((m['review_note'] ?? '').toString().isNotEmpty)
                              Text(
                                m['review_note'].toString(),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Theme.of(context).hintColor,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
      ],
    );
  }
}

// ==============================================================================
// مودال اجباری ثبت‌نام (اولین ورود)
// ==============================================================================
class _MandatoryRegistrationForm extends StatefulWidget {
  const _MandatoryRegistrationForm({required this.onRegistered});

  final ValueChanged<Map<String, dynamic>> onRegistered;

  @override
  State<_MandatoryRegistrationForm> createState() =>
      _MandatoryRegistrationFormState();
}

class _MandatoryRegistrationFormState extends State<_MandatoryRegistrationForm> {
  final _formKey = GlobalKey<FormState>();

  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _nationalId = TextEditingController();
  final _mobile = TextEditingController();
  final _secondaryMobile = TextEditingController();
  final _address = TextEditingController();

  // تاریخ تولد شمسی — انتخابگر آبشاری
  int? _birthYear;
  int? _birthMonth;
  int? _birthDay;

  String? _provinceCode;
  String? _city;

  bool _submitting = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  static const List<String> _monthNames = <String>[
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _nationalId.dispose();
    _mobile.dispose();
    _secondaryMobile.dispose();
    _address.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // تاریخ تولد
  // ---------------------------------------------------------------------------
  List<int> get _years {
    final currentJalaliYear = Jalali.now().year;
    return [for (var y = currentJalaliYear; y >= 1200; y--) y];
  }

  static bool _isLeapJalali(int year) => Jalali(year, 12, 1).monthLength == 30;

  String get _birthDateValue {
    final y = _birthYear, m = _birthMonth, d = _birthDay;
    if (y == null || m == null || d == null) return '';
    return '$y/${m.toString().padLeft(2, '0')}/${d.toString().padLeft(2, '0')}';
  }

  String get _birthDateLabel {
    final y = _birthYear, m = _birthMonth, d = _birthDay;
    if (y == null || m == null || d == null) return 'انتخاب تاریخ تولد';
    return '${fa(d)} ${_monthNames[m - 1]} ${fa(y)}';
  }

  Future<void> _pickBirthDate() async {
    var year = _birthYear ?? (_years.length > 30 ? _years[30] : _years.first);
    var month = _birthMonth ?? 1;
    var day = _birthDay ?? 1;

    final result = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(
            builder: (ctx, setSheetState) {
              final maxDay = month <= 6 ? 31 : (month <= 11 ? 30 : (_isLeapJalali(year) ? 30 : 29));
              if (day > maxDay) day = maxDay;
              return Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.52,
                  child: Column(
                    children: [
                      // دستگیره + عنوان
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                        child: Row(
                          children: [
                            const Icon(Icons.cake_outlined,
                                size: 20, color: Color(0xFF1E6FD9)),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'تاریخ تولد (شمسی)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('بستن'),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: Row(
                          children: [
                            // روز
                            Expanded(
                              child: _WheelColumn(
                                key: ValueKey<String>('day-$maxDay'),
                                title: 'روز',
                                items: [
                                  for (var i = 1; i <= maxDay; i++) fa(i),
                                ],
                                selectedIndex: day - 1,
                                onSelected: (i) => setSheetState(() => day = i + 1),
                              ),
                            ),
                            // ماه
                            Expanded(
                              flex: 2,
                              child: _WheelColumn(
                                title: 'ماه',
                                items: _monthNames,
                                selectedIndex: month - 1,
                                onSelected: (i) => setSheetState(() => month = i + 1),
                              ),
                            ),
                            // سال
                            Expanded(
                              child: _WheelColumn(
                                title: 'سال',
                                items: [for (final y in _years) fa(y)],
                                selectedIndex: _years.indexOf(year).clamp(0, _years.length - 1),
                                onSelected: (i) => setSheetState(() => year = _years[i]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () => Navigator.of(ctx).pop(<int>[year, month, day]),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF1E6FD9),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('تأیید تاریخ'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    if (mounted && result != null && result.length == 3) {
      setState(() {
        _birthYear = result[0];
        _birthMonth = result[1];
        _birthDay = result[2];
        _fieldErrors = Map<String, String>.from(_fieldErrors)..remove('birth_date');
      });
    }
  }

  // ---------------------------------------------------------------------------
  // ارسال
  // ---------------------------------------------------------------------------
  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });

    if (!_formKey.currentState!.validate()) return;

    if (_birthDateValue.isEmpty) {
      setState(() => _error = 'انتخاب تاریخ تولد الزامی است.');
      return;
    }
    final birth = Jalali(_birthYear!, _birthMonth!, _birthDay!);
    if (birth.toDateTime().isAfter(DateTime.now())) {
      setState(() => _error = 'تاریخ تولد نمی‌تواند در آینده باشد.');
      return;
    }
    if (_provinceCode == null) {
      setState(() => _error = 'انتخاب استان الزامی است.');
      return;
    }
    if (_city == null || _city!.isEmpty) {
      setState(() => _error = 'انتخاب شهر الزامی است.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final result = await MarketerApi.register(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        nationalId: _nationalId.text.trim(),
        birthDate: _birthDateValue,
        mobile: _mobile.text.trim(),
        secondaryMobile: _secondaryMobile.text.trim(),
        province: _provinceCode!,
        city: _city!,
        address: _address.text.trim(),
      );
      if (!mounted) return;
      widget.onRegistered(Map<String, dynamic>.from(result['marketer'] as Map));
    } on MarketerApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _fieldErrors = e.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'ثبت‌نام انجام نشد. اتصال اینترنت را بررسی کنید.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _serverError(String field) => _fieldErrors[field];

  @override
  Widget build(BuildContext context) {
    final cities = citiesOfProvince(_provinceCode);

    return PopScope(
      canPop: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E6FD9), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.assignment_ind_rounded, color: Colors.white, size: 26),
                    SizedBox(width: 8),
                    Text(
                      'تکمیل پرونده همکاری',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 8),
                Text(
                  'برای ورود به پنل همکار، تکمیل اطلاعات هویتی الزامی است. کد پرسنلی پس از ثبت به‌صورت خودکار صادر می‌شود.',
                  style: TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.7),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              children: [
                _RegField(
                  controller: _firstName,
                  label: 'نام',
                  icon: Icons.person_outline_rounded,
                  serverError: _serverError('first_name'),
                  validator: (v) => (v ?? '').trim().length < 2
                      ? 'نام باید حداقل ۲ حرف باشد.'
                      : null,
                ),
                _RegField(
                  controller: _lastName,
                  label: 'نام خانوادگی',
                  icon: Icons.person_outline_rounded,
                  serverError: _serverError('last_name'),
                  validator: (v) => (v ?? '').trim().length < 2
                      ? 'نام خانوادگی باید حداقل ۲ حرف باشد.'
                      : null,
                ),
                _RegField(
                  controller: _nationalId,
                  label: 'کد ملی',
                  icon: Icons.credit_card_rounded,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  digitsOnly: true,
                  serverError: _serverError('national_id'),
                  validator: (v) => isValidNationalId((v ?? '').trim())
                      ? null
                      : 'کد ملی ۱۰ رقمی معتبر نیست.',
                ),

                // ---------------- تاریخ تولد: انتخابگر آبشاری ----------------
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: _pickBirthDate,
                    borderRadius: BorderRadius.circular(10),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'تاریخ تولد (شمسی)',
                        isDense: true,
                        prefixIcon: const Icon(Icons.cake_outlined, size: 20),
                        suffixIcon: const Icon(Icons.expand_more_rounded, size: 20),
                        errorText: _serverError('birth_date'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        _birthDateLabel,
                        style: TextStyle(
                          fontSize: 13,
                          color: _birthYear == null
                              ? Colors.grey.shade600
                              : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ),

                _RegField(
                  controller: _mobile,
                  label: 'تلفن اول (همراه)',
                  hint: '۰۹۱۲۳۴۵۶۷۸۹',
                  icon: Icons.phone_iphone_rounded,
                  keyboardType: TextInputType.phone,
                  maxLength: 11,
                  digitsOnly: true,
                  serverError: _serverError('mobile'),
                  validator: (v) =>
                      RegExp(r'^09\d{9}$').hasMatch((v ?? '').trim())
                          ? null
                          : 'شماره همراه باید ۱۱ رقم و با 09 شروع شود.',
                ),
                _RegField(
                  controller: _secondaryMobile,
                  label: 'تلفن دوم (همراه یا ثابت با کد شهر)',
                  icon: Icons.phone_rounded,
                  keyboardType: TextInputType.phone,
                  maxLength: 11,
                  digitsOnly: true,
                  serverError: _serverError('secondary_mobile'),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (t.isEmpty) return 'وارد کردن تلفن دوم الزامی است.';
                    return RegExp(r'^0[1-9][0-9]{9}$').hasMatch(t)
                        ? null
                        : 'تلفن دوم را با صفر و کد شهر (برای تلفن ثابت) وارد کنید.';
                  },
                ),

                // ---------------- استان: باتم‌شیت نیم‌صفحه ----------------
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () async {
                      final picked = await _showPickerSheet(
                        title: 'انتخاب استان',
                        items: [for (final p in kIranProvinces) p.name],
                        selected: provinceNameByCode(_provinceCode),
                      );
                      if (!mounted || picked == null) return;
                      setState(() {
                        _provinceCode = provinceCodeByName(picked);
                        _city = null;
                        _fieldErrors = Map<String, String>.from(_fieldErrors)
                          ..remove('province')
                          ..remove('city');
                      });
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'استان',
                        isDense: true,
                        prefixIcon: const Icon(Icons.map_rounded, size: 20),
                        suffixIcon: const Icon(Icons.expand_more_rounded, size: 20),
                        errorText: _serverError('province'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        provinceNameByCode(_provinceCode) ?? 'انتخاب استان',
                        style: TextStyle(
                          fontSize: 13,
                          color: _provinceCode == null
                              ? Colors.grey.shade600
                              : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ),

                // ---------------- شهر: وابسته به استان ----------------
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: _provinceCode == null
                        ? null
                        : () async {
                            final picked = await _showPickerSheet(
                              title: 'انتخاب شهر',
                              items: cities,
                              selected: _city,
                            );
                            if (!mounted || picked == null) return;
                            setState(() {
                              _city = picked;
                              _fieldErrors = Map<String, String>.from(_fieldErrors)
                                ..remove('city');
                            });
                          },
                    borderRadius: BorderRadius.circular(10),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'شهر',
                        isDense: true,
                        enabled: _provinceCode != null,
                        prefixIcon: const Icon(Icons.location_city_rounded, size: 20),
                        suffixIcon: const Icon(Icons.expand_more_rounded, size: 20),
                        errorText: _serverError('city'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        _city ??
                            (_provinceCode == null
                                ? 'ابتدا استان را انتخاب کنید'
                                : 'انتخاب شهر'),
                        style: TextStyle(
                          fontSize: 13,
                          color: _city == null
                              ? Colors.grey.shade600
                              : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ),

                _RegField(
                  controller: _address,
                  label: 'آدرس دقیق سکونت',
                  icon: Icons.home_rounded,
                  maxLines: 3,
                  serverError: _serverError('address'),
                  validator: (v) => (v ?? '').trim().length < 10
                      ? 'نشانی باید حداقل ۱۰ حرف باشد.'
                      : null,
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFB91C1C).withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFB91C1C).withOpacity(0.3)),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFFB91C1C),
                  height: 1.6,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_circle_rounded, size: 20),
              label: Text(_submitting ? 'در حال ثبت...' : 'تأیید'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1E6FD9),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// باتم‌شیت نیم‌صفحه، راست‌چین، با فونت فارسی و بدون فضای سفید خالی.
  Future<String?> _showPickerSheet({
    required String title,
    required List<String> items,
    String? selected,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.55,
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: [
                      const Icon(Icons.list_alt_rounded,
                          size: 20, color: Color(0xFF1E6FD9)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('بستن'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: Colors.grey.shade100,
                    ),
                    itemBuilder: (_, i) {
                      final name = items[i];
                      final isSelected = name == selected;
                      return ListTile(
                        dense: true,
                        title: Text(
                          name,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected
                                ? const Color(0xFF1E6FD9)
                                : Colors.black87,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_rounded,
                                size: 18, color: Color(0xFF1E6FD9))
                            : null,
                        onTap: () => Navigator.of(ctx).pop(name),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// ستون چرخان انتخاب تاریخ (روز/ماه/سال).
class _WheelColumn extends StatefulWidget {
  const _WheelColumn({
    super.key,
    required this.title,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final String title;
  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<_WheelColumn> createState() => _WheelColumnState();
}

class _WheelColumnState extends State<_WheelColumn> {
  late FixedExtentScrollController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.selectedIndex.clamp(0, widget.items.length - 1);
    _controller = FixedExtentScrollController(initialItem: _index);
  }

  @override
  void didUpdateWidget(covariant _WheelColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    // اگر تعداد آیتم‌ها تغییر کرد (مثلاً روزهای اسفند) و ایندکس از محدوده خارج شد
    if (_index > widget.items.length - 1) {
      _index = widget.items.length - 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_controller.hasClients) _controller.jumpToItem(_index);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            widget.title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        Expanded(
          child: ListWheelScrollView.useDelegate(
            itemExtent: 38,
            diameterRatio: 1.6,
            perspective: 0.004,
            physics: const FixedExtentScrollPhysics(),
            controller: _controller,
            onSelectedItemChanged: (i) {
              _index = i;
              widget.onSelected(i);
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: widget.items.length,
              builder: (context, index) {
                final isSelected = index == _index;
                return Center(
                  child: Text(
                    widget.items[index],
                    style: TextStyle(
                      fontSize: isSelected ? 15 : 13,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected
                          ? const Color(0xFF1E6FD9)
                          : Colors.black54,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _RegField extends StatelessWidget {
  const _RegField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
    this.hint,
    this.keyboardType,
    this.maxLength,
    this.maxLines = 1,
    this.digitsOnly = false,
    this.serverError,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?) validator;
  final String? hint;
  final TextInputType? keyboardType;
  final int? maxLength;
  final int maxLines;
  final bool digitsOnly;
  final String? serverError;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        textAlign: TextAlign.right,
        inputFormatters: [
          if (digitsOnly) ...[_normalizeDigits, FilteringTextInputFormatter.digitsOnly],
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ],
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          isDense: true,
          prefixIcon: Icon(icon, size: 20),
          errorText: serverError,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

// ==============================================================================
// حالت خطا
// ==============================================================================
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 56, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, height: 1.7),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('تلاش دوباره'),
            ),
          ],
        ),
      ),
    );
  }
}
