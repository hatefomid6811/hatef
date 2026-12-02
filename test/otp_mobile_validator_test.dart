import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/widgets/otp_mobile_validator_widget.dart';

void main() {
  group('Iranian mobile validation', () {
    test('accepts ASCII, Persian and Arabic-Indic digits', () {
      expect(isValidIranianMobile('09123456789'), isTrue);
      expect(isValidIranianMobile('۰۹۱۲۳۴۵۶۷۸۹'), isTrue);
      expect(isValidIranianMobile('٠٩١٢٣٤٥٦٧٨٩'), isTrue);
      expect(normalizeIranianMobile('۰۹۱۲۳۴۵۶۷۸۹'), '09123456789');
    });

    test('rejects invalid prefix, length and non-digit characters', () {
      expect(isValidIranianMobile('08123456789'), isFalse);
      expect(isValidIranianMobile('0912345678'), isFalse);
      expect(isValidIranianMobile('091234567890'), isFalse);
      expect(isValidIranianMobile('09abcdefgh'), isFalse);
    });
  });

  group('Iranian national ID validation', () {
    test('accepts valid checksum and normalizes Persian/Arabic-Indic digits', () {
      expect(isValidIranianNationalId('0013542427'), isTrue);
      expect(isValidIranianNationalId('۰۰۱۳۵۴۲۴۲۷'), isTrue);
      expect(isValidIranianNationalId('٠٠١٣٥٤٢٤٢٧'), isTrue);
      expect(normalizeIranianNationalId(' ۰۰۱۳۵۴۲۴۲۷ '), '0013542427');
    });

    test('rejects bad checksum, repeated digits, and incorrect lengths', () {
      expect(isValidIranianNationalId('0013542428'), isFalse);
      expect(isValidIranianNationalId('1111111111'), isFalse);
      expect(isValidIranianNationalId('001354242'), isFalse);
      expect(isValidIranianNationalId('00135424270'), isFalse);
      expect(isValidIranianNationalId('00135A2427'), isFalse);
    });
  });

  group('OTP countdown', () {
    test('counts down to zero and enables resend only at zero', () {
      final timer = OtpCountdown();
      expect(timer.remainingSeconds, 60);
      expect(timer.canResend, isFalse);
      expect(timer.resend(), isFalse);
      for (var i = 0; i < 59; i++) { timer.tick(); }
      expect(timer.remainingSeconds, 1);
      expect(timer.canResend, isFalse);
      timer.tick();
      expect(timer.remainingSeconds, 0);
      expect(timer.canResend, isTrue);
    });

    test('resend restarts countdown and tick never goes below zero', () {
      final timer = OtpCountdown();
      for (var i = 0; i < 60; i++) { timer.tick(); }
      expect(timer.resend(), isTrue);
      expect(timer.remainingSeconds, 60);
      for (var i = 0; i < 62; i++) { timer.tick(); }
      expect(timer.remainingSeconds, 0);
    });
  });
}
