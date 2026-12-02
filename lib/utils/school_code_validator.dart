class SchoolCodeValidator {
  // پشتیبانی از فرمت‌های استاندارد (رقم‌محور و فرمت ترکیبی AB123456)
  static final RegExp _codeRegex = RegExp(r'^([A-Z]{2}[0-9]{6}|[0-9]{6,10})$');

  static bool isValid(String code) {
    return _codeRegex.hasMatch(code.trim().toUpperCase());
  }

  static String normalize(String code) {
    return code.trim().toUpperCase();
  }
}
