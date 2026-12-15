/// تبدیل همهٔ ارقام لاتین (0-9) در متن به ارقام فارسی (۰-۹).
/// فقط لایهٔ نمایش؛ مقادیر داخلی و ارسالی به API دست‌نخورده می‌مانند.
String faDigits(Object? input) {
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  return input
      .toString()
      .replaceAllMapped(RegExp(r'[0-9]'), (m) => fa[int.parse(m.group(0)!)]);
}
