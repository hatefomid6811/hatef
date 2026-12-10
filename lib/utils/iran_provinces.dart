// ==============================================================================
// استان‌های رسمی ایران (۳۱ استان) با کد دو رقمی — مطابق apps/tenants/services.py
// ==============================================================================

class IranProvince {
  const IranProvince(this.code, this.name);
  final String code;
  final String name;
}

const List<IranProvince> kIranProvinces = <IranProvince>[
  IranProvince('01', 'آذربایجان شرقی'),
  IranProvince('02', 'آذربایجان غربی'),
  IranProvince('03', 'اردبیل'),
  IranProvince('04', 'اصفهان'),
  IranProvince('05', 'البرز'),
  IranProvince('06', 'ایلام'),
  IranProvince('07', 'بوشهر'),
  IranProvince('08', 'تهران'),
  IranProvince('09', 'چهارمحال و بختیاری'),
  IranProvince('10', 'خراسان جنوبی'),
  IranProvince('11', 'خراسان رضوی'),
  IranProvince('12', 'خراسان شمالی'),
  IranProvince('13', 'خوزستان'),
  IranProvince('14', 'زنجان'),
  IranProvince('15', 'سمنان'),
  IranProvince('16', 'سیستان و بلوچستان'),
  IranProvince('17', 'فارس'),
  IranProvince('18', 'قزوین'),
  IranProvince('19', 'قم'),
  IranProvince('20', 'کردستان'),
  IranProvince('21', 'کرمان'),
  IranProvince('22', 'کرمانشاه'),
  IranProvince('23', 'کهگیلویه و بویراحمد'),
  IranProvince('24', 'گلستان'),
  IranProvince('25', 'گیلان'),
  IranProvince('26', 'لرستان'),
  IranProvince('27', 'مازندران'),
  IranProvince('28', 'مرکزی'),
  IranProvince('29', 'هرمزگان'),
  IranProvince('30', 'همدان'),
  IranProvince('31', 'یزد'),
];

String? provinceNameByCode(String? code) {
  if (code == null || code.isEmpty) return null;
  for (final p in kIranProvinces) {
    if (p.code == code) return p.name;
  }
  return null;
}

String? provinceCodeByName(String? name) {
  if (name == null || name.isEmpty) return null;
  for (final p in kIranProvinces) {
    if (p.name == name) return p.code;
  }
  return null;
}
