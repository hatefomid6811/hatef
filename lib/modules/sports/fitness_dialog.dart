import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../../services/api_client.dart';

const _cyan = Color(0xFF64E8FF);
const _violet = Color(0xFFB67AFF);
const _gold = Color(0xFFFFD359);
const _muted = Color(0xFFB6CADA);
const _white = Color(0xFFF2F7FF);
const _months = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];

String _digits(String value, {bool toPersian = true}) {
  const english = '0123456789';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < english.length; i++) {
    value = toPersian
        ? value.replaceAll(english[i], persian[i])
        : value
              .replaceAll(persian[i], english[i])
              .replaceAll(arabic[i], english[i]);
  }
  return toPersian ? value.replaceAll('.', '٫') : value.replaceAll('٫', '.');
}

String _number(num n) => _digits(n.toStringAsFixed(n % 1 == 0 ? 0 : 1));

int _monthOf(DateTime date) {
  final jalali = Jalali.fromDateTime(date);
  return jalali.year * 12 + jalali.month - 1;
}

class _Measurement {
  const _Measurement(this.height, this.weight, this.age);

  final double height;
  final double weight;
  final int age;

  double get bmi => weight / math.pow(height / 100, 2);

  bool get isValid =>
      height >= 30 &&
      height <= 300 &&
      weight >= 2 &&
      weight <= 700 &&
      age >= 1 &&
      age <= 120;

  Map<String, num> toJson() => {'height': height, 'weight': weight, 'age': age};

  static _Measurement? fromJson(Object? data) {
    if (data is! Map ||
        data['height'] is! num ||
        data['weight'] is! num ||
        data['age'] is! int) {
      return null;
    }
    final measurement = _Measurement(
      (data['height'] as num).toDouble(),
      (data['weight'] as num).toDouble(),
      data['age'] as int,
    );
    return measurement.isValid ? measurement : null;
  }
}

class FitnessDialog extends StatefulWidget {
  const FitnessDialog({super.key});

  @override
  State<FitnessDialog> createState() => _FitnessDialogState();
}

class _FitnessDialogState extends State<FitnessDialog> {
  static const _storage = FlutterSecureStorage();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _age = TextEditingController();
  final Map<int, _Measurement> _history = {};
  _Measurement? _result;
  String? _key;
  String? _token;
  String? _tenant;
  String? _inputError;
  String? _storageNote;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // Use the JWT subject only as a local storage namespace, not for authorization.
  String? _accountId(String? token) {
    final parts = token?.split('.');
    if (parts == null || parts.length != 3) return null;
    final claims = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    if (claims is! Map) return null;
    final id = claims['user_id'] ?? claims['sub'];
    return id is int || (id is String && id.trim().isNotEmpty) ? '$id' : null;
  }

  bool get _sameAccount =>
      ApiClient.token == _token && ApiClient.tenantId == _tenant;

  Future<void> _load() async {
    try {
      _token = await ApiClient.getToken();
      _tenant = ApiClient.tenantId;
      final account = _accountId(_token);
      if (account == null) {
        _storageNote = 'برای ذخیرهٔ روند ماهانه، وارد حساب خود شوید.';
        return;
      }
      final key =
          'sports_fitness_v1_${base64Url.encode(utf8.encode(jsonEncode([_tenant, account])))}';
      final raw = await _storage.read(key: key);
      if (!mounted || !_sameAccount) return;
      final history = raw == null
          ? <String, dynamic>{}
          : jsonDecode(raw) as Map<String, dynamic>;
      final now = _monthOf(DateTime.now());
      for (final entry in history.entries) {
        final month = int.tryParse(entry.key);
        final reading = _Measurement.fromJson(entry.value);
        if (month != null &&
            month >= now - 5 &&
            month <= now &&
            reading != null) {
          _history[month] = reading;
        }
      }
      _key = key;
      if (_history.isNotEmpty) {
        final latest = _history[_history.keys.reduce(math.max)]!;
        _result = latest;
        _height.text = _digits(latest.height.toString());
        _weight.text = _digits(latest.weight.toString());
        _age.text = _digits(latest.age.toString());
      }
    } catch (_) {
      _storageNote =
          'خواندن سوابق ممکن نشد؛ برای تلاش دوباره پنجره را باز کنید.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirm() async {
    if (_saving || _loading) return;
    final height = double.tryParse(
      _digits(_height.text.trim(), toPersian: false),
    );
    final weight = double.tryParse(
      _digits(_weight.text.trim(), toPersian: false),
    );
    final age = int.tryParse(_digits(_age.text.trim(), toPersian: false));
    final result = _Measurement(height ?? 0, weight ?? 0, age ?? 0);
    if (!result.isValid) {
      setState(
        () => _inputError =
            'قد را به سانتی‌متر، وزن را به کیلوگرم و سن را به سال وارد کنید.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final key = _sameAccount ? _key : null;
    setState(() {
      _inputError = null;
      _result = result;
      _saving = key != null;
      if (!_sameAccount) {
        _history.clear();
        _storageNote = 'حساب فعال تغییر کرده است؛ پنجره را دوباره باز کنید.';
      }
    });
    if (key == null) return;
    final now = _monthOf(DateTime.now());
    final next = Map<int, _Measurement>.of(_history)
      ..removeWhere((month, _) => month < now - 5 || month > now)
      ..[now] = result;
    try {
      await _storage.write(
        key: key,
        value: jsonEncode(
          next.map((month, value) => MapEntry('$month', value.toJson())),
        ),
      );
      if (!mounted) return;
      setState(() {
        if (_sameAccount) {
          _history
            ..clear()
            ..addAll(next);
          _storageNote = null;
        } else {
          _history.clear();
          _result = null;
          _storageNote = 'حساب فعال تغییر کرده است؛ پنجره را دوباره باز کنید.';
        }
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _storageNote = 'وزن ذخیره نشد؛ دوباره «تأیید» را بزنید.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    _age.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [_violet, _cyan, _violet],
              ),
              boxShadow: const [
                BoxShadow(color: Color(0x666949FF), blurRadius: 20),
                BoxShadow(color: Color(0x5542CFFF), blurRadius: 9),
              ],
            ),
            child: Material(
              color: const Color(0xFF071727),
              borderRadius: BorderRadius.circular(25),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(11, 8, 11, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'بستن',
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
                          style: IconButton.styleFrom(
                            foregroundColor: _white,
                            side: const BorderSide(color: _violet),
                          ),
                          icon: const Icon(Icons.close),
                        ),
                        const Expanded(
                          child: Text(
                            'تناسب اندام',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _white,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 48,
                          child: Icon(
                            Icons.monitor_heart_outlined,
                            color: _violet,
                            size: 30,
                            shadows: [Shadow(color: _cyan, blurRadius: 10)],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _personalDetails(),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final report = _report();
                        final chart = _chart();
                        if (constraints.maxWidth < 275 ||
                            MediaQuery.textScalerOf(context).scale(12) > 17) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              report,
                              const SizedBox(height: 10),
                              chart,
                            ],
                          );
                        }
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(flex: 7, child: chart),
                              const SizedBox(width: 8),
                              Expanded(flex: 5, child: report),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _personalDetails() => _panel(
    const Color(0xFF7471D4),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading('مشخصات فردی', Icons.person_rounded, _gold),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final fields = [
              _field('قد', 'سانتی‌متر', _height, Icons.height),
              _field('وزن', 'کیلوگرم', _weight, Icons.monitor_weight_outlined),
              _field('سن', 'سال', _age, Icons.cake_outlined, decimal: false),
            ];
            if (constraints.maxWidth < 238 ||
                MediaQuery.textScalerOf(context).scale(12) > 17) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  fields[0],
                  const SizedBox(height: 6),
                  fields[1],
                  const SizedBox(height: 6),
                  fields[2],
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: fields[0]),
                const SizedBox(width: 6),
                Expanded(child: fields[1]),
                const SizedBox(width: 6),
                Expanded(child: fields[2]),
              ],
            );
          },
        ),
        if (_inputError != null) ...[
          const SizedBox(height: 6),
          Text(
            _inputError!,
            style: const TextStyle(color: Color(0xFFFFABAA), fontSize: 12),
          ),
        ],
        const SizedBox(height: 10),
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF7627BD), Color(0xFF005BA9)],
              ),
              border: Border.all(color: _violet),
              boxShadow: const [
                BoxShadow(color: Color(0x887445FF), blurRadius: 10),
              ],
            ),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: _white,
                disabledForegroundColor: _muted,
                minimumSize: const Size(132, 44),
              ),
              onPressed: _loading || _saving ? null : _confirm,
              icon: _saving || _loading
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _cyan,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 20),
              label: const Text(
                'تأیید',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _field(
    String label,
    String unit,
    TextEditingController controller,
    IconData icon, {
    bool decimal = true,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    decoration: BoxDecoration(
      color: const Color(0xFF0C2436),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFF294256)),
    ),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _muted, size: 14),
            const SizedBox(width: 3),
            Text(label, style: const TextStyle(color: _white, fontSize: 12)),
          ],
        ),
        Semantics(
          label: '$label، $unit',
          child: TextField(
            controller: controller,
            enabled: !_loading && !_saving,
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            textInputAction: decimal
                ? TextInputAction.next
                : TextInputAction.done,
            onSubmitted: decimal ? null : (_) => _confirm(),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: const TextStyle(color: _white, fontSize: 15),
            cursorColor: _cyan,
            decoration: InputDecoration(
              hintText: unit,
              hintStyle: const TextStyle(color: _muted, fontSize: 10),
              isDense: true,
              filled: false,
              contentPadding: const EdgeInsets.symmetric(vertical: 7),
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _report() {
    final result = _result;
    final adult = result != null && result.age >= 20;
    final heightMeters = (result?.height ?? 0) / 100;
    final square = heightMeters * heightMeters;
    return _panel(
      _gold,
      Column(
        children: [
          _heading('گزارش وضعیت تناسب اندام', Icons.insights_rounded, _gold),
          const SizedBox(height: 9),
          const Icon(
            Icons.accessibility_new_rounded,
            color: _cyan,
            size: 49,
            shadows: [
              Shadow(color: _cyan, blurRadius: 13),
              Shadow(color: _violet, blurRadius: 8),
            ],
          ),
          const SizedBox(height: 8),
          if (result == null)
            const Text(
              'مشخصات را وارد کنید و «تأیید» را بزنید.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: _muted),
            )
          else ...[
            Text(
              'وزن ثبت‌شده: ${_number(result.weight)} کیلوگرم',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _gold, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              'شاخص تودهٔ بدنی: ${_digits(result.bmi.toStringAsFixed(1))}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _white, fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(
              adult
                  ? 'بازهٔ تقریبی وزن بر اساس BMI بزرگسالان: ${_number(18.5 * square)} تا ${_number(24.9 * square)} کیلوگرم'
                  : 'برای افراد زیر ۲۰ سال، تفسیر BMI به سن و جنس و نمودار رشد بستگی دارد.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 10, height: 1.55),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chart() {
    final now = _monthOf(DateTime.now());
    final months = List<double?>.generate(
      6,
      (i) => _history[now - 5 + i]?.weight,
    );
    final count = months.whereType<double>().length;
    final summary = List.generate(6, (i) {
      final value = months[i];
      return value == null
          ? ''
          : '${_months[(now - 5 + i) % 12]}: ${_number(value)} کیلوگرم';
    }).where((text) => text.isNotEmpty).join('، ');
    return _panel(
      _cyan,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading('نمودار ماهانه', Icons.trending_up, _cyan),
          const SizedBox(height: 8),
          if (count == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Text(
                'هنوز وزنی ثبت نشده است.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            )
          else ...[
            Semantics(
              label: 'روند ماهانهٔ وزن: $summary',
              child: CustomPaint(
                size: const Size(double.infinity, 118),
                painter: _WeightChart(months, firstMonth: now - 5),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              count == 1
                  ? 'برای رسم خط، وزن را در ماه دیگری هم ثبت کنید.'
                  : 'ماه شمسی · وزن به کیلوگرم',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 10),
            ),
          ],
          if (_storageNote != null) ...[
            const SizedBox(height: 6),
            Text(
              _storageNote!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _gold, fontSize: 10),
            ),
          ],
        ],
      ),
    );
  }

  Widget _panel(Color color, Widget child) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: const Color(0xFF0A2032),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: color.withOpacity(.84)),
      boxShadow: [BoxShadow(color: color.withOpacity(.20), blurRadius: 7)],
    ),
    child: child,
  );

  Widget _heading(String title, IconData icon, Color color) => Row(
    children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            color: color == _cyan ? _white : color,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ),
    ],
  );
}

class _WeightChart extends CustomPainter {
  _WeightChart(this.values, {required this.firstMonth});

  final List<double?> values;
  final int firstMonth;

  void _label(Canvas canvas, String value, Offset anchor, double alignment) {
    final label = TextPainter(
      text: TextSpan(
        text: value,
        style: const TextStyle(color: _muted, fontSize: 9),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    label.paint(
      canvas,
      Offset(anchor.dx - alignment * label.width, anchor.dy - label.height / 2),
    );
    label.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final weights = values.whereType<double>();
    if (weights.isEmpty || size.width <= 34) return;
    final minWeight = weights.reduce(math.min);
    final maxWeight = weights.reduce(math.max);
    final low = (minWeight - 1).floorToDouble();
    final step = math.max(1, ((maxWeight + 1 - low) / 3).ceil());
    const left = 28.0;
    final right = size.width - 7;
    const top = 8.0;
    final bottom = size.height - 21;
    double x(int i) => right - i * (right - left) / (values.length - 1);
    final grid = Paint()..color = const Color(0xFF244255);
    for (var i = 0; i <= 3; i++) {
      final y = bottom - i * (bottom - top) / 3;
      canvas.drawLine(Offset(left, y), Offset(right, y), grid);
      _label(canvas, _number(low + i * step), Offset(left - 4, y), 1);
    }
    for (var i = 0; i < values.length; i++) {
      _label(
        canvas,
        _number((firstMonth + i) % 12 + 1),
        Offset(x(i), bottom + 12),
        .5,
      );
    }
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        if (values[i] case final double weight)
          Offset(x(i), bottom - (weight - low) * (bottom - top) / (step * 3)),
    ];
    if (points.length > 1) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        final from = points[i - 1];
        final to = points[i];
        final middleX = (from.dx + to.dx) / 2;
        // Keep the curve between the measured values; never overshoot a point.
        path.cubicTo(middleX, from.dy, middleX, to.dy, to.dx, to.dy);
      }
      final pen = Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = _cyan;
      canvas.drawPath(
        path,
        pen
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        path,
        pen
          ..strokeWidth = 2
          ..maskFilter = null,
      );
    }
    for (final point in points) {
      canvas.drawCircle(point, 3, Paint()..color = _cyan);
      canvas.drawCircle(point, 1.3, Paint()..color = _white);
    }
  }

  @override
  bool shouldRepaint(_WeightChart oldDelegate) =>
      firstMonth != oldDelegate.firstMonth ||
      List.generate(
        values.length,
        (i) => values[i] != oldDelegate.values[i],
      ).contains(true);
}
