import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/iran_locations.dart';
import '../services/subscription_contract.dart';
import '../services/subscription_flow_api.dart';
import '../utils/school_code_validator.dart';

const _accent = Color(0xFFBA5000);
const _plans = {
  'one_month': '۱ ماهه',
  'three_months': '۳ ماهه',
  'summer': 'تابستان',
  'one_year': '۱ ساله',
};
const _icons = {
  'school': (Icons.school_outlined, 'مدرسه'),
  'book': (Icons.menu_book_outlined, 'کتاب'),
  'star': (Icons.star_outline_rounded, 'ستاره'),
  'badge': (Icons.verified_outlined, 'نشان'),
};

enum _Flow { choose, registration, renewal, receipt }

class SubscriptionRegistrationScreen extends StatefulWidget {
  const SubscriptionRegistrationScreen({
    super.key,
    this.api = const SubscriptionFlowApi(),
  });

  static Future<void> open(BuildContext context) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const SubscriptionRegistrationScreen(),
  );

  final SubscriptionFlowApi api;

  @override
  State<SubscriptionRegistrationScreen> createState() =>
      _SubscriptionRegistrationScreenState();
}

class _SubscriptionRegistrationScreenState
    extends State<SubscriptionRegistrationScreen>
    with WidgetsBindingObserver {
  var _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  final _name = TextEditingController();
  final _family = TextEditingController();
  final _nationalId = TextEditingController();
  final _mobile = TextEditingController();
  final _referral = TextEditingController();
  final _school = TextEditingController();
  final _identifier = TextEditingController();
  final _otp = TextEditingController();

  _Flow _flow = _Flow.choose;
  int _step = 0;
  bool _busy = false;
  String? _error;
  String? _province;
  String? _city;
  String? _plan;
  String? _icon;
  PlatformFile? _logo;
  Map<String, int?>? _prices;
  String? _priceError;
  bool _loadingPrices = false;
  Timer? _referralTimer;
  int _referralVersion = 0;
  String? _referralState;
  String? _challenge;
  String? _renewalToken;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _quote;
  SubscriptionContract _contract = SubscriptionContract.draft;
  bool _loadingContract = false;
  bool _contractAccepted = false;
  String? _receipt;
  String? _paymentStatus;
  Uri? _gateway;
  bool _checkOnResume = false;
  bool _checkWhenIdle = false;
  bool _smsSent = false;
  bool _renewed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _referralTimer?.cancel();
    _scroll.dispose();
    for (final controller in [
      _name,
      _family,
      _nationalId,
      _mobile,
      _referral,
      _school,
      _identifier,
      _otp,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _checkOnResume) {
      _checkOnResume = false;
      if (_receipt != null) {
        if (_busy) {
          _checkWhenIdle = true;
        } else {
          unawaited(_checkPayment());
        }
      }
    }
  }

  void _change(VoidCallback change) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      final before = (_flow, _step, _challenge != null);
      _error = null;
      change();
      if (before != (_flow, _step, _challenge != null)) {
        _form = GlobalKey<FormState>();
      }
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on SubscriptionUnavailable {
      if (mounted)
        setState(() => _error = 'سرویس آنلاین اشتراک در این نسخه فعال نیست.');
    } catch (_) {
      if (mounted)
        setState(
          () => _error =
              'انجام عملیات ممکن نشد. اتصال را بررسی و دوباره تلاش کنید.',
        );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (_checkWhenIdle) {
          _checkWhenIdle = false;
          if (_receipt != null) unawaited(_checkPayment());
        }
      }
    }
  }

  void _start(_Flow flow) {
    _change(() {
      _flow = flow;
      _step = 0;
      _plan = null;
      _quote = null;
      _contractAccepted = false;
      _challenge = null;
      _renewalToken = null;
      _profile = null;
      _otp.clear();
      _identifier.clear();
    });
  }

  void _go(int step) {
    _change(() {
      _step = step;
      _quote = null;
      _contractAccepted = false;
    });
    if ((_flow == _Flow.registration && step == 3) ||
        (_flow == _Flow.renewal && step == 3)) {
      unawaited(_loadContract());
    }
    if ((_flow == _Flow.registration && step == 1) ||
        (_flow == _Flow.renewal && step == 2)) {
      unawaited(_loadPrices());
    }
  }

  Future<void> _loadContract() async {
    if (_loadingContract || _busy) return;
    setState(() {
      _loadingContract = true;
      _contractAccepted = false;
    });
    var contract = SubscriptionContract.draft;
    try {
      contract = SubscriptionContract.fromJson(await widget.api.contractDocuments());
    } catch (_) {
      // The offline draft remains readable but cannot authorize checkout.
    }
    if (!mounted) return;
    setState(() {
      _contract = contract;
      _loadingContract = false;
      _contractAccepted = false;
    });
  }

  Future<void> _loadPrices() async {
    if (_loadingPrices) return;
    setState(() {
      _loadingPrices = true;
      _priceError = null;
      _prices = null;
    });
    try {
      final data = await widget.api.call('plans');
      final raw = data['prices'] as Map<String, dynamic>;
      final prices = <String, int?>{};
      for (final key in _plans.keys) {
        final value = raw[key];
        if (value != null && (value is! int || value <= 0))
          throw const FormatException();
        prices[key] = value as int?;
      }
      if (mounted) setState(() => _prices = prices);
    } on SubscriptionUnavailable {
      if (mounted)
        setState(
          () => _priceError = 'تعرفه‌های آنلاین در این نسخه فعال نیستند.',
        );
    } catch (_) {
      if (mounted) setState(() => _priceError = 'دریافت تعرفه‌ها ممکن نشد.');
    } finally {
      if (mounted) setState(() => _loadingPrices = false);
    }
  }

  void _referralChanged(String value) {
    _referralTimer?.cancel();
    final version = ++_referralVersion;
    final code = subscriptionDigits(value.trim());
    setState(() => _referralState = code.isEmpty ? null : 'checking');
    if (code.isEmpty) return;
    _referralTimer = Timer(const Duration(milliseconds: 350), () async {
      String state;
      try {
        final data = await widget.api.call('check-referral', {
          'referral_code': code,
        });
        state = (data['valid'] as bool) ? 'valid' : 'invalid';
      } catch (_) {
        state = 'unavailable';
      }
      if (mounted && version == _referralVersion)
        setState(() => _referralState = state);
    });
  }

  Future<void> _pickLogo() => _run(() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'webp'],
      withData: true,
    );
    if (!mounted || result == null) return;
    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty || bytes.length > 2 * 1024 * 1024) {
      setState(() => _error = 'حجم نشان مدرسه باید حداکثر ۲ مگابایت باشد.');
      return;
    }
    setState(() => _logo = file);
  });

  Future<void> _pickIcon() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: SimpleDialog(
          title: const Text('انتخاب آیکون مدرسه'),
          children: [
            for (final entry in _icons.entries)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, entry.key),
                child: ListTile(
                  leading: Icon(entry.value.$1, color: _accent),
                  title: Text(entry.value.$2),
                  trailing: _icon == entry.key
                      ? const Icon(Icons.check_circle, color: _accent)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) setState(() => _icon = selected);
  }

  String get _lookupValue =>
      subscriptionMobile(_identifier.text) ??
      SchoolCodeValidator.normalize(_identifier.text);

  Future<void> _requestOtp() => _run(() async {
    final data = await widget.api.call('renewal-challenge', {
      'identifier': _lookupValue,
    });
    final challenge = _requiredString(data, 'challenge');
    if (!mounted) return;
    _change(() {
      _challenge = challenge;
      _otp.clear();
    });
  });

  Future<void> _verifyOtp() => _run(() async {
    final data = await widget.api.call('renewal-verify', {
      'challenge': _challenge,
      'otp': subscriptionDigits(_otp.text.trim()),
    });
    if (data['verified'] == false) {
      if (mounted) setState(() => _error = 'کد تأیید نادرست یا منقضی شده است.');
      return;
    }
    if (data['verified'] != true) throw const FormatException();
    final token = _requiredString(data, 'renewal_token');
    final profile = data['profile'] as Map<String, dynamic>;
    if (!mounted) return;
    _change(() {
      _renewalToken = token;
      _profile = profile;
      _step = 1;
    });
  });

  Map<String, dynamic> _registration() => {
    'first_name': _name.text.trim(),
    'last_name': _family.text.trim(),
    'national_id': subscriptionDigits(_nationalId.text.trim()),
    'mobile': subscriptionMobile(_mobile.text),
    'province': _province,
    'city': _city,
    'school_name': _school.text.trim(),
    'icon_id': _icon,
    if (_referralState == 'valid')
      'referral_code': subscriptionDigits(_referral.text.trim()),
  };

  Future<void> _getQuote() => _run(() async {
    final renewal = _flow == _Flow.renewal;
    final data = await widget.api.call('quote', {
      'kind': renewal ? 'renewal' : 'registration',
      'plan_id': _plan,
      if (renewal)
        'renewal_token': _renewalToken
      else
        'registration': _registration(),
    });
    if (!mounted) return;
    if (data['referral_valid'] == false && !renewal) {
      setState(() {
        _referralState = 'invalid';
        _error =
            'کد معرف دیگر معتبر نیست. به بخش مشخصات فردی برگردید و آن را اصلاح یا حذف کنید.';
      });
      return;
    }
    _requiredString(data, 'quote_id');
    final base = data['base_toman'];
    final discount = data['discount_toman'];
    final total = data['total_toman'];
    if (base is! int ||
        discount is! int ||
        total is! int ||
        discount < 0 ||
        total <= 0 ||
        base - discount != total) {
      throw const FormatException();
    }
    setState(() {
      _quote = data;
      _contractAccepted = false;
    });
  });

  Future<void> _startPayment() async {
    final version = _contract.version;
    if (!_contractAccepted || version == null || _loadingContract || _quote == null) return;
    var launch = false;
    await _run(() async {
      final stored = await widget.api.pendingReceipt();
      if (!mounted) return;
      if (stored != null && stored.isNotEmpty) {
        _showReceipt(stored);
        await _readPayment();
        return;
      }
      final bytes = _flow == _Flow.registration ? _logo?.bytes : null;
      final data = await widget.api.call('start-payment', {
        'quote_id': _quote!['quote_id'],
        'accepted_contract_version': version,
        'accepts_contract': true,
        if (bytes != null) 'logo_base64': base64Encode(bytes),
      });
      final receipt = _requiredString(data, 'receipt');
      if (!mounted) return;
      _showReceipt(receipt);
      await widget.api.saveReceipt(receipt);
      final gateway = widget.api.allowedGateway(
        _requiredString(data, 'gateway_url'),
      );
      if (gateway == null) throw const FormatException();
      if (!mounted) return;
      setState(() {
        _gateway = gateway;
        _paymentStatus = 'pending';
      });
      launch = true;
    });
    if (mounted && launch) await _openGateway();
  }

  void _showReceipt(String receipt) => _change(() {
    _flow = _Flow.receipt;
    _receipt = receipt;
    _paymentStatus = null;
    _gateway = null;
    _checkOnResume = false;
    _checkWhenIdle = false;
  });

  Future<void> _resumePayment() => _run(() async {
    final receipt = _receipt ?? await widget.api.pendingReceipt();
    if (!mounted) return;
    if (receipt == null || receipt.isEmpty) {
      setState(() => _error = 'پرداختی برای پیگیری روی این دستگاه پیدا نشد.');
      return;
    }
    _showReceipt(receipt);
    await _readPayment();
  });

  Future<void> _openGateway() => _run(() async {
    final gateway = _gateway;
    final receipt = _receipt;
    if (gateway == null || receipt == null) return;
    await widget.api.saveReceipt(receipt);
    if (!mounted) return;
    _checkOnResume = true;
    try {
      if (!await launchUrl(gateway, mode: LaunchMode.externalApplication))
        throw const FormatException();
    } catch (_) {
      _checkOnResume = false;
      rethrow;
    }
  });

  Future<void> _checkPayment() => _run(_readPayment);

  Future<void> _readPayment() async {
    final data = await widget.api.call('payment-status', {'receipt': _receipt});
    final status = _requiredString(data, 'status');
    if (!['pending', 'confirmed', 'closed'].contains(status))
      throw const FormatException();
    final gateway = data['gateway_url'];
    final kind = data['kind'];
    if (status == 'confirmed' && !['registration', 'renewal'].contains(kind))
      throw const FormatException();
    if (!mounted) return;
    setState(() {
      _paymentStatus = status;
      _gateway = status == 'pending' && gateway is String
          ? widget.api.allowedGateway(gateway)
          : null;
      _smsSent = status == 'confirmed' && data['sms_sent'] == true;
      _renewed = kind == 'renewal';
    });
  }

  Future<void> _finishReceipt() => _run(() async {
    await widget.api.clearReceipt();
    if (!mounted) return;
    _change(() {
      _receipt = null;
      _checkOnResume = false;
      _flow = _Flow.choose;
      if (_paymentStatus == 'confirmed' && !_renewed) {
        for (final controller in [
          _name,
          _family,
          _nationalId,
          _mobile,
          _referral,
          _school,
        ]) {
          controller.clear();
        }
        _province = null;
        _city = null;
        _icon = null;
        _logo = null;
        _referralState = null;
      }
    });
  });

  static String _requiredString(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! String || value.trim().isEmpty) throw const FormatException();
    return value;
  }

  String _money(int amount) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    final grouped = amount.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '٬',
    );
    return '${grouped.replaceAllMapped(RegExp(r'[0-9]'), (match) => fa[int.parse(match[0]!)])} تومان';
  }

  InputDecoration _decoration(String title, IconData icon) => InputDecoration(
    labelText: title,
    prefixIcon: Icon(icon),
    border: const OutlineInputBorder(),
  );

  Widget _field(
    TextEditingController controller,
    String title,
    IconData icon, {
    TextInputType? keyboard,
    String? Function(String)? validate,
    ValueChanged<String>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      keyboardType: keyboard,
      textDirection: keyboard == null ? null : TextDirection.ltr,
      decoration: _decoration(title, icon),
      onChanged: onChanged,
      validator: (value) => validate == null
          ? ((value ?? '').trim().isEmpty ? 'این فیلد الزامی است.' : null)
          : validate(value ?? ''),
    ),
  );

  Widget _dropdown(
    String title,
    IconData icon,
    String? value,
    Map<String, String> items,
    ValueChanged<String?>? onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: _decoration(title, icon),
      items: [
        for (final item in items.entries)
          DropdownMenuItem(value: item.key, child: Text(item.value)),
      ],
      onChanged: _busy ? null : onChanged,
      validator: (value) =>
          value == null ? 'لطفاً یک گزینه انتخاب کنید.' : null,
    ),
  );

  Widget _locationPicker({
    Key? key,
    required Key tapTargetKey,
    required String title,
    required IconData icon,
    required String? value,
    required List<String> options,
    required ValueChanged<String> onSelected,
    String? disabledHint,
  }) {
    final enabled = !_busy && options.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FormField<String>(
        key: key,
        initialValue: value,
        enabled: enabled,
        validator: (choice) => choice == null && options.isNotEmpty
            ? '$title را انتخاب کنید.'
            : null,
        builder: (field) => InkWell(
          key: tapTargetKey,
          borderRadius: BorderRadius.circular(4),
          onTap: !enabled
              ? null
              : () async {
                  final choice = await showDialog<String>(
                    context: context,
                    builder: (_) => _LocationSearchDialog(
                      title: title,
                      options: options,
                      selected: value,
                      accent: _accent,
                    ),
                  );
                  if (!mounted || !field.mounted || choice == null) return;
                  field.didChange(choice);
                  onSelected(choice);
                },
          child: InputDecorator(
            isEmpty: value == null && (enabled || disabledHint == null),
            decoration: _decoration(title, icon).copyWith(
              enabled: enabled,
              floatingLabelAlignment: FloatingLabelAlignment.start,
              errorText: field.errorText,
              suffixIcon: const Icon(Icons.arrow_drop_down),
            ),
            child: Text(
              value ?? (enabled ? '' : disabledHint ?? ''),
              textAlign: TextAlign.start,
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(
    String title,
    VoidCallback? onPressed, {
    bool secondary = false,
  }) {
    return secondary
        ? OutlinedButton(
            onPressed: _busy ? null : onPressed,
            child: Text(title),
          )
        : FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _accent),
            onPressed: _busy ? null : onPressed,
            child: Text(title),
          );
  }

  bool _validate() => _form.currentState?.validate() ?? false;

  List<Widget> _identity() {
    final cities = iranProvinceCities[_province] ?? const <String>[];
    final status = switch (_referralState) {
      'checking' => 'در حال بررسی کد معرف…',
      'valid' => 'کد معرف معتبر است.',
      'invalid' => 'کد معرف نامعتبر است.',
      'unavailable' =>
        'بررسی کد ممکن نشد؛ دوباره تلاش کنید یا کد اختیاری را حذف کنید.',
      _ => null,
    };
    return [
      _field(_name, 'نام', Icons.person_outline),
      _field(_family, 'نام خانوادگی', Icons.people_outline),
      _field(
        _nationalId,
        'کد ملی (۱۰ رقم)',
        Icons.badge_outlined,
        keyboard: TextInputType.number,
        validate: (value) => isSubscriptionNationalId(value)
            ? null
            : 'کد ملی باید دقیقاً ۱۰ رقم باشد.',
      ),
      _field(
        _mobile,
        'شماره موبایل',
        Icons.phone_android,
        keyboard: TextInputType.phone,
        validate: (value) => subscriptionMobile(value) == null
            ? 'شماره موبایل ایران را درست وارد کنید.'
            : null,
      ),
      _locationPicker(
        tapTargetKey: const ValueKey('subscription-province-picker'),
        title: 'استان',
        icon: Icons.location_city,
        value: _province,
        options: iranProvinces,
        onSelected: (value) {
          if (value == _province) return;
          setState(() {
            _province = value;
            _city = null;
          });
        },
      ),
      _locationPicker(
        key: ValueKey(_province),
        tapTargetKey: const ValueKey('subscription-city-picker'),
        title: 'شهر',
        icon: Icons.place_outlined,
        value: _city,
        options: cities,
        disabledHint: 'ابتدا استان را انتخاب کنید.',
        onSelected: (value) => setState(() => _city = value),
      ),
      _field(
        _referral,
        'کد معرف (اختیاری)',
        Icons.card_giftcard,
        onChanged: _referralChanged,
        validate: (value) => value.trim().isEmpty || _referralState == 'valid'
            ? null
            : 'صبر کنید تا بررسی شود یا کد را اصلاح یا حذف کنید.',
      ),
      if (status != null)
        Semantics(
          liveRegion: true,
          child: Text(
            status,
            style: TextStyle(
              color: _referralState == 'valid' ? Colors.green.shade800 : null,
            ),
          ),
        ),
      if (_referralState == 'unavailable')
        TextButton(
          onPressed: () => _referralChanged(_referral.text),
          child: const Text('بررسی دوباره کد معرف'),
        ),
      _button('ادامه', () {
        if (_validate()) _go(1);
      }),
    ];
  }

  List<Widget> _tariff(int next) {
    final prices = _prices;
    return [
      if (_loadingPrices) const LinearProgressIndicator(),
      _dropdown(
        'تعرفه اشتراک',
        Icons.calendar_month_outlined,
        _plan,
        _plans,
        (value) => setState(() => _plan = value),
      ),
      if (_plan != null && prices?[_plan] != null)
        Text('مبلغ تعرفه: ${_money(prices![_plan]!)}')
      else if (_plan != null && prices != null)
        const Text('مبلغ این تعرفه هنوز تنظیم نشده است.'),
      if (_priceError != null) ...[
        Text(_priceError!),
        TextButton(onPressed: _loadPrices, child: const Text('تلاش دوباره')),
      ] else if (prices != null &&
          prices.values.every((price) => price == null)) ...[
        const Text('هنوز مبلغ هیچ تعرفه‌ای تنظیم نشده است.'),
        TextButton(
          onPressed: _loadPrices,
          child: const Text('به‌روزرسانی تعرفه‌ها'),
        ),
      ],
      _button('ادامه', _plan != null ? () => _go(next) : null),
    ];
  }

  List<Widget> _branding() => [
    _field(_school, 'نام مدرسه', Icons.school_outlined),
    _button('انتخاب آیکون اختصاصی', _pickIcon, secondary: true),
    if (_icon != null)
      ListTile(
        leading: Icon(_icons[_icon]!.$1, color: _accent),
        title: Text(_icons[_icon]!.$2),
      ),
    _button('انتخاب نشان مدرسه (اختیاری)', _pickLogo, secondary: true),
    if (_logo?.bytes != null)
      ListTile(
        leading: Image.memory(
          _logo!.bytes!,
          width: 44,
          height: 44,
          cacheWidth: 128,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined),
        ),
        title: Text(_logo!.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: IconButton(
          tooltip: 'حذف نشان',
          icon: const Icon(Icons.delete_outline),
          onPressed: _busy ? null : () => setState(() => _logo = null),
        ),
      ),
    _button('ادامه', () {
      if (!_validate()) return;
      if (_icon == null) {
        setState(() => _error = 'آیکون مدرسه را انتخاب کنید.');
        return;
      }
      _go(3);
    }),
  ];

  List<Widget> _identify() => _challenge == null
      ? [
          const Text(
            'شناسهٔ ۸ رقمی مدرسه یا شماره موبایل ثبت‌شده را وارد کنید.',
          ),
          const SizedBox(height: 12),
          _field(
            _identifier,
            'شناسهٔ ۸ رقمی مدرسه یا موبایل',
            Icons.badge_outlined,
            keyboard: TextInputType.phone,
            validate: (value) =>
                SchoolCodeValidator.isValid(value) ||
                    subscriptionMobile(value) != null
                ? null
                : 'شناسه یا شماره موبایل معتبر نیست.',
          ),
          _button('دریافت کد تأیید', () {
            if (_validate()) unawaited(_requestOtp());
          }),
        ]
      : [
          const Text(
            'اگر اشتراکی با این مشخصات ثبت شده باشد، کد تأیید به شمارهٔ ثبت‌شده ارسال می‌شود.',
          ),
          const SizedBox(height: 12),
          _field(
            _otp,
            'کد تأیید پیامکی',
            Icons.lock_outline,
            keyboard: TextInputType.number,
            validate: (value) =>
                RegExp(r'^[0-9]{6}$').hasMatch(subscriptionDigits(value.trim()))
                ? null
                : 'کد تأیید ۶ رقمی را وارد کنید.',
          ),
          _button('تأیید و نمایش اشتراک', () {
            if (_validate()) unawaited(_verifyOtp());
          }),
          _button('ارسال دوباره کد', _requestOtp, secondary: true),
        ];

  List<Widget> _savedProfile() {
    const fields = {
      'first_name': 'نام',
      'last_name': 'نام خانوادگی',
      'national_id': 'کد ملی',
      'mobile': 'موبایل',
      'province': 'استان',
      'city': 'شهر',
      'school_name': 'نام مدرسه',
      'status_label': 'وضعیت اشتراک',
    };
    final icon = _icons[_profile?['icon_id']];
    return [
      const Text('اطلاعات ذخیره‌شده فقط برای تأیید نمایش داده می‌شود.'),
      for (final field in fields.entries)
        ListTile(
          dense: true,
          title: Text(field.value),
          subtitle: Text(_profile?[field.key]?.toString() ?? '—'),
        ),
      ListTile(
        dense: true,
        leading: Icon(icon?.$1 ?? Icons.school_outlined),
        title: const Text('آیکون اختصاصی'),
        subtitle: Text(icon?.$2 ?? '—'),
      ),
      _button('تأیید و انتخاب تعرفه', () => _go(2)),
    ];
  }

  Future<void> _showContractDocument(String key) => showDialog<void>(
    context: context,
    builder: (context) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        title: Text('${SubscriptionContract.titles[key]}${_contract.version == null ? ' — پیش‌نویس' : ''}'),
        content: SingleChildScrollView(
          child: SelectableText(_contract.documents[key]!),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('بستن'),
          ),
        ],
      ),
    ),
  );

  List<Widget> _contractSection() => [
    const Divider(),
    const Text('اسناد خرید اشتراک', style: TextStyle(fontWeight: FontWeight.bold)),
    if (_loadingContract) const LinearProgressIndicator(),
    if (_contract.version == null)
      const Text('این متن‌ها پیش‌نویس‌اند و قابل پذیرش نیستند. برای خرید، نسخهٔ منتشرشده لازم است.'),
    Wrap(
      children: [
        for (final entry in SubscriptionContract.titles.entries)
          TextButton(
            onPressed: () => _showContractDocument(entry.key),
            child: Text(entry.value),
          ),
      ],
    ),
    if (!_loadingContract)
      TextButton(
        onPressed: _busy ? null : _loadContract,
        child: const Text('دریافت آخرین نسخهٔ اسناد'),
      ),
    CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: _contractAccepted,
      onChanged: _busy || _loadingContract || _contract.version == null || _quote == null
          ? null
          : (value) => setState(() => _contractAccepted = value == true),
      title: const Text('تأیید می‌کنم از طرف مدرسه اختیار خرید اشتراک دارم و شرایط استفاده و توافق‌نامه سطح خدمت را می‌پذیرم.'),
    ),
  ];

  List<Widget> _payment() => [
    Text('تعرفه انتخابی: ${_plans[_plan] ?? '—'}'),
    if (_quote == null) ...[
      if (_loadingPrices) const LinearProgressIndicator(),
      if (!_loadingPrices && _prices?[_plan] == null) ...[
        Text(_priceError ?? 'تا تعیین مبلغ تعرفه، پرداخت در دسترس نیست.'),
        _button('به‌روزرسانی تعرفه‌ها', _loadPrices, secondary: true),
      ],
      _button('دریافت پیش‌فاکتور', _prices?[_plan] != null ? _getQuote : null),
    ] else ...[
      const Divider(),
      Text('مبلغ پایه: ${_money(_quote!['base_toman'] as int)}'),
      Text('تخفیف: ${_money(_quote!['discount_toman'] as int)}'),
      Text(
        'مبلغ نهایی: ${_money(_quote!['total_toman'] as int)}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
    ],
    ..._contractSection(),
    if (_quote != null)
      _button('رفتن به درگاه پرداخت', _contractAccepted ? _startPayment : null),
  ];

  List<Widget> _paymentReceipt() => switch (_paymentStatus) {
    'confirmed' => [
      Text(
        _renewed
            ? 'تمدید اشتراک تأیید شد؛ شناسهٔ قبلی شما تغییر نکرده است.'
            : 'پرداخت تأیید و اشتراک مدرسه فعال شد.',
      ),
      Text(
        _smsSent
            ? (_renewed
                  ? 'پیامک تأیید تمدید ارسال شد.'
                  : 'پیامک تأیید، همراه با شناسهٔ ۸ رقمی ورود، ارسال شد.')
            : 'ارسال پیامک هنوز تأیید نشده است.',
      ),
      if (!_smsSent)
        _button('بررسی دوباره وضعیت پیامک', _checkPayment, secondary: true),
      _button('پایان', _finishReceipt),
    ],
    'closed' => [
      const Text('پرداخت نهایی نشد و اشتراک فعال یا تمدید نشده است.'),
      _button('بازگشت', _finishReceipt),
    ],
    _ => [
      const Text(
        'وضعیت پرداخت از سرور استعلام می‌شود. تا تأیید پرداخت، اشتراک فعال یا تمدید نمی‌شود.',
      ),
      if (_gateway != null)
        _button('باز کردن درگاه پرداخت', _openGateway, secondary: true),
      _button('استعلام وضعیت پرداخت', _checkPayment),
    ],
  };

  void _back() {
    if (_flow == _Flow.renewal && _step == 0 && _challenge != null) {
      _change(() {
        _challenge = null;
        _renewalToken = null;
        _profile = null;
        _otp.clear();
      });
    } else if (_step == 0) {
      _start(_Flow.choose);
    } else {
      _go(_step - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (title, children) = switch (_flow) {
      _Flow.choose => (
        'ثبت اشتراک مدرسه',
        <Widget>[
          const Text('مسیر موردنظر خود را انتخاب کنید.'),
          const SizedBox(height: 14),
          _button('ثبت‌نام جدید (بار اول)', () => _start(_Flow.registration)),
          _button(
            'تمدید اشتراک کاربران قبلی',
            () => _start(_Flow.renewal),
            secondary: true,
          ),
          TextButton(
            onPressed: _busy ? null : _resumePayment,
            child: const Text('پیگیری پرداخت قبلی'),
          ),
        ],
      ),
      _Flow.registration => switch (_step) {
        0 => ('مشخصات فردی', _identity()),
        1 => ('تعرفه اشتراک', _tariff(2)),
        2 => ('اطلاعات و هویت بصری مدرسه', _branding()),
        _ => ('پرداخت و تأییدیه', _payment()),
      },
      _Flow.renewal => switch (_step) {
        0 => ('تشخیص هویت', _identify()),
        1 => ('اطلاعات ذخیره‌شده', _savedProfile()),
        2 => ('تعرفه تمدید', _tariff(3)),
        _ => ('پرداخت تمدید', _payment()),
      },
      _Flow.receipt => ('وضعیت پرداخت', _paymentReceipt()),
    };
    final staged = _flow == _Flow.registration || _flow == _Flow.renewal;
    return PopScope(
      canPop: !_busy,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ColoredBox(
                  color: _accent,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 16,
                      top: 6,
                      bottom: 6,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.school_outlined, color: Colors.white),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'بستن',
                          color: Colors.white,
                          disabledColor: Colors.white38,
                          onPressed: _busy
                              ? null
                              : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                ),
                if (staged)
                  LinearProgressIndicator(
                    value: (_step + 1) / 4,
                    color: _accent,
                  ),
                if (_busy) const LinearProgressIndicator(),
                Flexible(
                  child: SingleChildScrollView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (staged)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                'مرحلهٔ ${'۱۲۳۴'[_step]} از ۴',
                                style: const TextStyle(color: _accent),
                              ),
                            ),
                          ...children,
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                          if (staged)
                            TextButton(
                              onPressed: _busy ? null : _back,
                              child: const Text('بازگشت'),
                            ),
                        ],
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
  }
}

class _LocationSearchDialog extends StatefulWidget {
  const _LocationSearchDialog({
    required this.title,
    required this.options,
    required this.selected,
    required this.accent,
  });

  final String title;
  final List<String> options;
  final String? selected;
  final Color accent;

  @override
  State<_LocationSearchDialog> createState() => _LocationSearchDialogState();
}

class _LocationSearchDialogState extends State<_LocationSearchDialog> {
  final _search = TextEditingController();
  static final _ignored = RegExp(r'[\s\u200C\u200D\u064B-\u065F\u0640]');

  String _normalize(String value) => value
      .replaceAll('ي', 'ی')
      .replaceAll('ى', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll(_ignored, '');

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _normalize(_search.text);
    final results = widget.options
        .where((option) => _normalize(option).contains(query))
        .toList(growable: false);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: SizedBox(
          width: 440,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'انتخاب ${widget.title}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'بستن',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('subscription-location-search'),
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.start,
                  decoration: InputDecoration(
                    labelText: 'جست‌وجوی نام ${widget.title}',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'پاک کردن جست‌وجو',
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.clear),
                          ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: results.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text('گزینه‌ای پیدا نشد.'),
                          )
                        : ListView.builder(
                            key: ValueKey(query),
                            primary: false,
                            shrinkWrap: true,
                            itemCount: results.length,
                            itemBuilder: (context, index) {
                              final option = results[index];
                              final selected = option == widget.selected;
                              return ListTile(
                                title: Text(option, textAlign: TextAlign.start),
                                selected: selected,
                                selectedColor: widget.accent,
                                trailing: selected
                                    ? const Icon(Icons.check)
                                    : null,
                                onTap: () => Navigator.of(context).pop(option),
                              );
                            },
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
