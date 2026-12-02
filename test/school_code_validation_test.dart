import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/screens/login_screen.dart';

void main() {
  group('strict school code validation', () {
    test('accepts exactly eight digits with province prefix 01..31', () {
      expect(validateSchoolCodeFrontend('01123456'), isNull);
      expect(validateSchoolCodeFrontend('31000001'), isNull);
    });
    test('rejects blank, malformed, short, long, and invalid province codes', () {
      for (final value in <String?>[null, '', '  ', '00123456', '32123456',
        '0123456', '011234567', '۰۱۱۲۳۴۵۶', '01ABCDEF']) {
        expect(validateSchoolCodeFrontend(value), isNotNull, reason: '$value');
      }
    });
  });
}
