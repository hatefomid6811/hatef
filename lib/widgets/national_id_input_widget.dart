import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Converts Persian and Arabic-Indic numeral input to ASCII before validation.
String normalizeNationalIdDigits(String value) => value.replaceAllMapped(
      RegExp(r'[۰-۹٠-٩]'),
      (match) {
        final code = match.group(0)!.codeUnitAt(0);
        final digit = code >= 0x06f0 ? code - 0x06f0 : code - 0x0660;
        return String.fromCharCode(0x30 + digit);
      },
    ).trim();

/// Iranian 10-digit national ID checksum (Mod-11), excluding uniform digits.
bool isValidNationalIdValue(String value) {
  final id = normalizeNationalIdDigits(value);
  if (!RegExp(r'^[0-9]{10}$').hasMatch(id) || RegExp(r'^(.)\1{9}$').hasMatch(id)) return false;
  var sum = 0;
  for (var i = 0; i < 9; i++) {
    sum += int.parse(id[i]) * (10 - i);
  }
  final remainder = sum % 11;
  final expected = remainder < 2 ? remainder : 11 - remainder;
  return int.parse(id[9]) == expected;
}

class _NationalIdFormatter extends TextInputFormatter {
  const _NationalIdFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final normalized = normalizeNationalIdDigits(newValue.text);
    if (!RegExp(r'^[0-9]*$').hasMatch(normalized) || normalized.length > 10) return oldValue;
    final offset = newValue.selection.baseOffset.clamp(0, normalized.length);
    return newValue.copyWith(
      text: normalized,
      selection: TextSelection.collapsed(offset: offset),
      composing: TextRange.empty,
    );
  }
}

/// National-ID text input. Native TextField editing includes clipboard paste.
class NationalIdInputWidget extends StatelessWidget {
  const NationalIdInputWidget({super.key, required this.controller, this.enabled = true});

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: const [_NationalIdFormatter()],
        decoration: const InputDecoration(labelText: 'کد ملی ۱۰ رقمی'),
      );
}
