/// اعتبارسنجی کد مدرسه — فرمت رسمی سرور: PPXXXXXX
/// دو رقم اول = کد استان (۰۱..۳۱)، شش رقم بعد = شمارندهٔ ترتیبی.
/// نمونه: 08000001 (تهران، اولین مدرسه)
class SchoolCodeValidator {
  static final RegExp _codeRegex = RegExp(r'^[0-9]{8}$');

  static const String errorText = 'کد مدرسه باید ۸ رقم باشد؛ نمونه: 08000001';

  static bool isValid(String code) {
    return _codeRegex.hasMatch(normalize(code));
  }

  /// حذف فاصله‌ها و تبدیل ارقام فارسی/عربی به لاتین.
  static String normalize(String code) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (final rune in code.trim().runes) {
      final ch = String.fromCharCode(rune);
      final faIndex = fa.indexOf(ch);
      final arIndex = ar.indexOf(ch);
      if (faIndex >= 0) {
        buffer.write(faIndex);
      } else if (arIndex >= 0) {
        buffer.write(arIndex);
      } else if (ch.trim().isNotEmpty) {
        buffer.write(ch.toUpperCase());
      }
    }
    return buffer.toString();
  }
}
