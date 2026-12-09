import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../widgets/persistent_shell.dart';
import '../utils/school_code_validator.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _schoolCodeController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  final FocusNode _schoolCodeFocusNode = FocusNode();
  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _codeFocusNode = FocusNode();

  static const FlutterSecureStorage _secureStorage =
      FlutterSecureStorage();

  static const int _resendDuration = 60;

  Timer? _resendTimer;

  bool _otpSent = false;
  bool _isLoading = false;

  int _remainingSeconds = 0;

  String? _errorMessage;

  /// تبدیل اعداد فارسی و عربی به انگلیسی
  String _normalizeDigits(String value) {
    const faDigits = '۰۱۲۳۴۵۶۷۸۹';
    const arDigits = '٠١٢٣٤٥٦٧٨٩';
    const enDigits = '0123456789';

    var normalized = value.trim();

    for (var i = 0; i < 10; i++) {
      normalized = normalized
          .replaceAll(faDigits[i], enDigits[i])
          .replaceAll(arDigits[i], enDigits[i]);
    }

    return normalized;
  }

  String get _normalizedPhone {
    return _normalizeDigits(_phoneController.text)
        .replaceAll(RegExp(r'\s+'), '');
  }

  String get _normalizedOtp {
    return _normalizeDigits(_codeController.text)
        .replaceAll(RegExp(r'\s+'), '');
  }

  String get _normalizedSchoolCode {
    return SchoolCodeValidator.normalize(_schoolCodeController.text);
  }

  void _setLoading(bool value) {
    if (!mounted) return;

    setState(() {
      _isLoading = value;
    });
  }

  void _showError(String message) {
    if (!mounted) return;

    setState(() {
      _errorMessage = message;
    });
  }

  void _clearError() {
    if (_errorMessage == null || !mounted) return;

    setState(() {
      _errorMessage = null;
    });
  }

  String? _validateSchoolCode(String? value) {
    final schoolCode = SchoolCodeValidator.normalize(value ?? '');

    if (schoolCode.isEmpty) {
      return 'کد مدرسه را وارد کنید.';
    }

    if (!SchoolCodeValidator.isValid(schoolCode)) {
      return SchoolCodeValidator.errorText;
    }

    return null;
  }

  String? _validatePhone(String? value) {
    final phone = _normalizeDigits(value ?? '')
        .replaceAll(RegExp(r'\s+'), '');

    if (phone.isEmpty) {
      return 'شماره موبایل را وارد کنید.';
    }

    if (!RegExp(r'^09\d{9}$').hasMatch(phone)) {
      return 'شماره موبایل باید با 09 شروع شود و 11 رقم باشد.';
    }

    return null;
  }

  String? _validateOtp(String? value) {
    final code = _normalizeDigits(value ?? '')
        .replaceAll(RegExp(r'\s+'), '');

    if (code.isEmpty) {
      return 'کد تأیید را وارد کنید.';
    }

    if (!RegExp(r'^\d{4,6}$').hasMatch(code)) {
      return 'کد تأیید باید بین 4 تا 6 رقم باشد.';
    }

    return null;
  }

  void _startResendTimer() {
    _resendTimer?.cancel();

    if (!mounted) return;

    setState(() {
      _remainingSeconds = _resendDuration;
    });

    _resendTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_remainingSeconds <= 1) {
          timer.cancel();

          setState(() {
            _remainingSeconds = 0;
          });

          return;
        }

        setState(() {
          _remainingSeconds--;
        });
      },
    );
  }

  String _formatRemainingTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _extractApiError(
    Object error, {
    required String fallbackMessage,
  }) {
    final message = error.toString().toLowerCase();

    if (message.contains('timeout')) {
      return 'زمان اتصال به سرور به پایان رسید. دوباره تلاش کنید.';
    }

    if (message.contains('socket') ||
        message.contains('network') ||
        message.contains('connection')) {
      return 'اتصال اینترنت یا ارتباط با سرور برقرار نیست.';
    }

    return fallbackMessage;
  }

  Future<void> _requestOtp({
    bool isResend = false,
  }) async {
    FocusScope.of(context).unfocus();
    _clearError();

    final schoolCodeError =
        _validateSchoolCode(_schoolCodeController.text);
    final phoneError = _validatePhone(_phoneController.text);

    if (schoolCodeError != null || phoneError != null) {
      _formKey.currentState?.validate();
      return;
    }

    final schoolCode = _normalizedSchoolCode;
    final phone = _normalizedPhone;

    _schoolCodeController.text = schoolCode;
    _phoneController.text = phone;

    _setLoading(true);

    try {
      await ApiClient.setTenantId(schoolCode);
      final dynamic otpResult = await ApiClient.requestOtp(phone);

      if (!mounted) return;

      // حالت توسعه: تا اتصال درگاه پیامک، کد از پاسخ سرور پر می‌شود.
      String? devCode;
      if (otpResult is Map) {
        final raw = otpResult['dev_code'];
        if (raw != null && raw.toString().trim().isNotEmpty) {
          devCode = raw.toString().trim();
        }
      }

      setState(() {
        _otpSent = true;
        _isLoading = false;
        _errorMessage = null;

        if (!isResend) {
          _codeController.clear();
        }
        if (devCode != null) {
          _codeController.text = devCode;
        }
      });

      _startResendTimer();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _codeFocusNode.requestFocus();
        }
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              devCode != null
                  ? 'کد تأیید (حالت توسعه): $devCode'
                  : (isResend
                      ? 'کد تأیید مجدداً ارسال شد.'
                      : 'کد تأیید برای شماره $phone ارسال شد.'),
            ),
          ),
        );
    } catch (error) {
      _setLoading(false);

      _showError(
        _extractApiError(
          error,
          fallbackMessage:
              'ارسال کد تأیید انجام نشد. لطفاً دوباره تلاش کنید.',
        ),
      );
    }
  }

  Future<void> _resendOtp() async {
    if (_isLoading || _remainingSeconds > 0) return;

    await _requestOtp(isResend: true);
  }

  Future<void> _verifyOtp() async {
    FocusScope.of(context).unfocus();
    _clearError();

    final otpError = _validateOtp(_codeController.text);

    if (otpError != null) {
      _formKey.currentState?.validate();
      return;
    }

    final phone = _normalizedPhone;
    final code = _normalizedOtp;

    _codeController.text = code;

    _setLoading(true);

    try {
      final dynamic result = await ApiClient.verifyOtp(phone, code);

      if (!mounted) return;

      if (result is! Map) {
        _setLoading(false);
        _showError('پاسخ دریافتی از سرور معتبر نیست.');
        return;
      }

      // اصلاح خطاهای دسترسی به کلیدهای توکن
      final accessToken = result['access']?.toString();
      final refreshToken = result['refresh']?.toString();

      if (accessToken == null || accessToken.isEmpty) {
        _setLoading(false);
        _showError('کد تأیید نامعتبر یا منقضی شده است.');
        return;
      }

      await _secureStorage.write(
        key: 'access_token',
        value: accessToken,
      );

      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _secureStorage.write(
          key: 'refresh_token',
          value: refreshToken,
        );
      } else {
        await _secureStorage.delete(key: 'refresh_token');
      }

      await _secureStorage.write(
        key: 'school_code',
        value: _normalizedSchoolCode,
      );

      await _secureStorage.write(
        key: 'user_phone',
        value: phone,
      );

      // نقش کاربر برای شاخه‌بندی منوی کناری (مدیر/کارمند در برابر دانش‌آموز).
      final role = (result['role'] ?? result['user_role'] ?? '').toString();
      if (role.trim().isNotEmpty) {
        await _secureStorage.write(key: 'user_role', value: role.trim());
      } else {
        await _secureStorage.delete(key: 'user_role');
      }

      if (!mounted) return;

      _resendTimer?.cancel();

      final apiClient = Provider.of<ApiClientInstance>(context, listen: false);

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PersistentShell(apiClient: apiClient),
        ),
      );
    } catch (error) {
      _setLoading(false);

      _showError(
        _extractApiError(
          error,
          fallbackMessage:
              'احراز هویت انجام نشد. کد تأیید را بررسی کنید.',
        ),
      );
    }
  }

  void _changePhoneNumber() {
    if (_isLoading) return;

    _resendTimer?.cancel();
    _codeController.clear();

    setState(() {
      _otpSent = false;
      _remainingSeconds = 0;
      _errorMessage = null;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _phoneFocusNode.requestFocus();
      }
    });
  }

  Future<void> _handleMainAction() async {
    if (_isLoading) return;

    if (_otpSent) {
      await _verifyOtp();
    } else {
      await _requestOtp();
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();

    _schoolCodeController.dispose();
    _phoneController.dispose();
    _codeController.dispose();

    _schoolCodeFocusNode.dispose();
    _phoneFocusNode.dispose();
    _codeFocusNode.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ورود به سامانه هاتف'),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Form(
                  key: _formKey,
                  autovalidateMode:
                      AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.school_rounded,
                        size: 72,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _otpSent
                            ? 'تأیید شماره موبایل'
                            : 'ورود به حساب کاربری',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _otpSent
                            ? 'کد ارسال‌شده به شماره $_normalizedPhone را وارد کنید.'
                            : 'برای دریافت کد تأیید، اطلاعات زیر را وارد کنید.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),

                      if (_errorMessage != null) ...[
                        _ErrorBox(
                          message: _errorMessage!,
                          onClose: _clearError,
                        ),
                        const SizedBox(height: 16),
                      ],

                      TextFormField(
                        controller: _schoolCodeController,
                        focusNode: _schoolCodeFocusNode,
                        enabled: !_otpSent && !_isLoading,
                        textCapitalization:
                            TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        maxLength: 8,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'کد مدرسه',
                          hintText: '08000001',
                          prefixIcon: Icon(
                            Icons.apartment_rounded,
                          ),
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                        validator: _validateSchoolCode,
                        onChanged: (_) => _clearError(),
                        onFieldSubmitted: (_) {
                          _phoneFocusNode.requestFocus();
                        },
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        controller: _phoneController,
                        focusNode: _phoneFocusNode,
                        enabled: !_otpSent && !_isLoading,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        textInputAction: _otpSent
                            ? TextInputAction.next
                            : TextInputAction.done,
                        maxLength: 11,
                        autofillHints: const [
                          AutofillHints.telephoneNumber,
                        ],
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9۰-۹٠-٩]'),
                          ),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'شماره موبایل',
                          hintText: '09123456789',
                          prefixIcon: Icon(
                            Icons.phone_android_rounded,
                          ),
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                        validator: _validatePhone,
                        onChanged: (_) => _clearError(),
                        onFieldSubmitted: (_) {
                          if (!_otpSent) {
                            _handleMainAction();
                          }
                        },
                      ),

                      if (_otpSent) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _codeController,
                          focusNode: _codeFocusNode,
                          enabled: !_isLoading,
                          keyboardType: TextInputType.number,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.center,
                          textInputAction: TextInputAction.done,
                          maxLength: 6,
                          autofillHints: const [
                            AutofillHints.oneTimeCode,
                          ],
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9۰-۹٠-٩]'),
                            ),
                          ],
                          style: theme.textTheme.titleLarge?.copyWith(
                            letterSpacing: 8,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'کد تأیید',
                            hintText: '----',
                            prefixIcon: Icon(
                              Icons.password_rounded,
                            ),
                            border: OutlineInputBorder(),
                            counterText: '',
                          ),
                          validator: _validateOtp,
                          onChanged: (_) => _clearError(),
                          onFieldSubmitted: (_) {
                            _handleMainAction();
                          },
                        ),
                        const SizedBox(height: 12),

                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton.icon(
                              onPressed:
                                  _isLoading ? null : _changePhoneNumber,
                              icon: const Icon(
                                Icons.edit_rounded,
                                size: 18,
                              ),
                              label: const Text('ویرایش اطلاعات'),
                            ),
                            if (_remainingSeconds > 0)
                              Text(
                                'ارسال مجدد تا '
                                '${_formatRemainingTime(_remainingSeconds)}',
                                style:
                                    theme.textTheme.bodySmall?.copyWith(
                                  color: theme
                                      .colorScheme.onSurfaceVariant,
                                ),
                              )
                            else
                              TextButton(
                                onPressed:
                                    _isLoading ? null : _resendOtp,
                                child: const Text('ارسال مجدد کد'),
                              ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 24),

                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed:
                              _isLoading ? null : _handleMainAction,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  _otpSent
                                      ? 'تأیید و ورود'
                                      : 'دریافت کد تأیید',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({
    required this.message,
    required this.onClose,
  });

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsetsDirectional.only(
        start: 12,
        top: 8,
        bottom: 8,
      ),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.error.withOpacity(0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: colorScheme.onErrorContainer,
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            tooltip: 'بستن',
            icon: Icon(
              Icons.close_rounded,
              color: colorScheme.onErrorContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}
