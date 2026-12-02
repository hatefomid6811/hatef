import 'dart:async';
import 'package:flutter/material.dart';
import 'national_id_input_widget.dart';

/// Normalizes Persian (۰-۹) and Arabic-Indic (٠-٩) digits to ASCII.
String normalizeIranianDigits(String value) => value.replaceAllMapped(
      RegExp(r'[۰-۹٠-٩]'),
      (match) {
        final code = match.group(0)!.codeUnitAt(0);
        final digit = code >= 0x06f0 ? code - 0x06f0 : code - 0x0660;
        return String.fromCharCode(0x30 + digit);
      },
    );


/// Normalize national-ID digits and validate the Iranian 10-digit checksum.
String normalizeIranianNationalId(String value) => normalizeIranianDigits(value).trim();
bool isValidIranianNationalId(String value) {
  final id = normalizeIranianNationalId(value);
  if (!RegExp(r'^[0-9]{10}$').hasMatch(id) || RegExp(r'^(.)\1{9}$').hasMatch(id)) return false;
  final check = int.parse(id[9]);
  var sum = 0;
  for (var i = 0; i < 9; i++) { sum += int.parse(id[i]) * (10 - i); }
  final remainder = sum % 11;
  return remainder < 2 ? check == remainder : check == 11 - remainder;
}

/// Accepts only an Iranian mobile number in the form 09xxxxxxxxx.
String normalizeIranianMobile(String value) => normalizeIranianDigits(value).trim();
bool isValidIranianMobile(String value) =>
    RegExp(r'^09[0-9]{9}$').hasMatch(normalizeIranianMobile(value));

/// Small deterministic state holder; [tick] makes countdown behavior testable.
class OtpCountdown {
  OtpCountdown({this.durationSeconds = 60})
      : remainingSeconds = durationSeconds;

  final int durationSeconds;
  int remainingSeconds;
  bool get canResend => remainingSeconds == 0;

  void start() => remainingSeconds = durationSeconds;

  void tick() {
    if (remainingSeconds > 0) remainingSeconds--;
  }

  bool resend() {
    if (!canResend) return false;
    start();
    return true;
  }
}

/// Phone + OTP form with validation, a 60-second countdown, and resend.
class OtpMobileValidatorWidget extends StatefulWidget {
  const OtpMobileValidatorWidget({
    super.key,
    required this.onRequestOtp,
    required this.onVerifyOtp,
    this.countdownSeconds = 60,
  });

  final Future<void> Function(String phone, String nationalId) onRequestOtp;
  final Future<void> Function(String phone, String nationalId, String code) onVerifyOtp;
  final int countdownSeconds;

  @override
  State<OtpMobileValidatorWidget> createState() => _OtpMobileValidatorWidgetState();
}

class _OtpMobileValidatorWidgetState extends State<OtpMobileValidatorWidget> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _nationalIdController = TextEditingController();
  late final OtpCountdown _countdown;
  Timer? _timer;
  bool _otpSent = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _countdown = OtpCountdown(durationSeconds: widget.countdownSeconds);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _codeController.dispose();
    _nationalIdController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _countdown.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _countdown.tick();
        if (_countdown.canResend) _timer?.cancel();
      });
    });
  }

  Future<void> _requestOtp() async {
    final phone = normalizeIranianMobile(_phoneController.text);
    final nationalId = normalizeIranianNationalId(_nationalIdController.text);
    if (!isValidIranianNationalId(nationalId)) {
      setState(() => _error = 'کد ملی باید ۱۰ رقم معتبر باشد.');
      return;
    }
    if (!isValidIranianMobile(phone)) {
      setState(() => _error = 'شماره موبایل باید ۱۱ رقم و با ۰۹ شروع شود.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await widget.onRequestOtp(phone, nationalId);
      if (!mounted) return;
      setState(() => _otpSent = true);
      _startCountdown();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyOtp() async {
    final phone = normalizeIranianMobile(_phoneController.text);
    final nationalId = normalizeIranianNationalId(_nationalIdController.text);
    if (!isValidIranianNationalId(nationalId)) {
      setState(() => _error = 'کد ملی باید ۱۰ رقم معتبر باشد.');
      return;
    }
    if (!isValidIranianMobile(phone)) {
      setState(() => _error = 'شماره موبایل باید ۱۱ رقم و با ۰۹ شروع شود.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await widget.onVerifyOtp(
        phone,
        nationalId,
        normalizeIranianDigits(_codeController.text).trim(),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NationalIdInputWidget(controller: _nationalIdController),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'شماره موبایل'),
          ),
          if (_otpSent) ...[
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'کد تایید'),
            ),
            const SizedBox(height: 8),
            Text(_countdown.canResend
                ? 'امکان ارسال مجدد کد فراهم است.'
                : 'ارسال مجدد پس از ${_countdown.remainingSeconds} ثانیه'),
            TextButton(
              onPressed: !_busy && _countdown.canResend ? _requestOtp : null,
              child: const Text('ارسال مجدد کد'),
            ),
            ElevatedButton(
              onPressed: _busy ? null : _verifyOtp,
              child: const Text('تایید و ورود'),
            ),
          ] else
            ElevatedButton(
              onPressed: _busy ? null : _requestOtp,
              child: const Text('دریافت کد تایید'),
            ),
          if (_busy) const Center(child: CircularProgressIndicator()),
          if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
      );
}
