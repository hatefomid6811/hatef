import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/widgets/national_id_input_widget.dart';

void main() {
  group('Iranian national ID validation', () {
    test('accepts valid ASCII and Persian/Arabic digit IDs', () {
      expect(isValidNationalIdValue('0013542427'), isTrue);
      expect(normalizeNationalIdDigits('۰۰۱۳۵۴۲۴۲۷'), '0013542427');
      expect(isValidNationalIdValue('٠٠١٣٥٤٢٤٢٧'), isTrue);
    });

    test('rejects incorrect checksum, wrong length, and uniform digits', () {
      for (final value in ['0013542428', '1111111111', '123456789', '12345678901']) {
        expect(isValidNationalIdValue(value), isFalse, reason: value);
      }
    });
  });
}
