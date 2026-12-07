import "dart:io";

import "package:flutter/material.dart";
import "package:image_picker/image_picker.dart";

import "../services/api_client.dart";
import "subscription_tariffs_screen.dart";

enum RegistrationKind { subscription, advertisement }

class ScreenRegistrationSubscription extends StatefulWidget {
  const ScreenRegistrationSubscription({
    super.key,
    this.initialKind = RegistrationKind.subscription,
  });

  final RegistrationKind initialKind;

  @override
  State<ScreenRegistrationSubscription> createState() =>
      _ScreenRegistrationSubscriptionState();
}

class _ScreenRegistrationSubscriptionState
    extends State<ScreenRegistrationSubscription> {
  static const Color _bg = Color(0xFFF8FAFC);
  static const Color _primary = Color(0xFF0F62FE);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _hint = Color(0xFF64748B);
  static const Color _red = Color(0xFFDC2626);

  static const List<String> _levels = <String>[
    "ابتدایی",
    "متوسطه اول",
    "متوسطه دوم",
  ];

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nationalId = TextEditingController();
  final _phone = TextEditingController();
  final _schoolName = TextEditingController();
  final _details = TextEditingController();

  bool _isLoading = false;
  late RegistrationKind _kind;
  String? _educationLevel;
  File? _logoFile;
  String? _logoError;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
  }

  @override
  void dispose() {
    _name.dispose();
    _nationalId.dispose();
    _phone.dispose();
    _schoolName.dispose();
    _details.dispose();
    super.dispose();
  }

  String get _title =>
      _kind == RegistrationKind.subscription ? "ثبت اشتراک" : "ثبت آگهی";

  Future<void> _pickLogo() async {
    try {
      final picked = await ImagePicker()
          .pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (picked == null) return;
      final file = File(picked.path);
      final size = await file.length();
      if (size > 3 * 1024 * 1024) {
        setState(() => _logoError = "حجم تصویر باید کمتر از ۳ مگابایت باشد.");
        return;
      }
      setState(() {
        _logoFile = file;
        _logoError = null;
      });
    } catch (_) {
      setState(() => _logoError = "انتخاب تصویر انجام نشد. دوباره تلاش کنید.");
    }
  }

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final ok = await ApiClient.submitSubscriptionRequest(
      applicantName: _name.text.trim(),
      nationalId: _nationalId.text.trim(),
      mobile: _phone.text.trim(),
      schoolName: _schoolName.text.trim(),
      kind: _kind == RegistrationKind.subscription
          ? "subscription"
          : "advertisement",
      educationLevel: _educationLevel,
      details: _details.text.trim(),
      logo: _logoFile,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? "درخواست شما با موفقیت در سیستم ثبت شد."
              : "خطا در ارتباط با سرور. لطفاً دوباره تلاش کنید.",
        ),
        backgroundColor: ok ? Colors.green : _red,
      ),
    );
    if (ok) Navigator.pop(context);
  }

  InputDecoration _dec(String label, {String? hint}) {
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: _hint, fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: b(_border),
      focusedBorder: b(_primary, 1.6),
      errorBorder: b(_red),
      focusedErrorBorder: b(_red, 1.6),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: _primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logoPicker() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.image_outlined, size: 18, color: _primary),
              SizedBox(width: 8),
              Text(
                "لوگو یا تصویر مدرسه (اختیاری)",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_logoFile == null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _pickLogo,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: const Text("انتخاب تصویر از گالری"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _primary,
                  side: const BorderSide(color: _border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    _logoFile!,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _logoFile!.path.split(Platform.pathSeparator).last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _hint),
                  ),
                ),
                IconButton(
                  tooltip: "تغییر",
                  onPressed: _pickLogo,
                  icon: const Icon(Icons.refresh, size: 20, color: _primary),
                ),
                IconButton(
                  tooltip: "حذف",
                  onPressed: () => setState(() => _logoFile = null),
                  icon: const Icon(Icons.delete_outline, size: 20, color: _red),
                ),
              ],
            ),
          if (_logoError != null) ...[
            const SizedBox(height: 8),
            Text(
              _logoError!,
              style: const TextStyle(fontSize: 12, color: _red),
            ),
          ],
        ],
      ),
    );
  }

  Widget _kindChip(String label, RegistrationKind value) {
    final selected = _kind == value;
    return GestureDetector(
      onTap: () => setState(() => _kind = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? _primary : _hint,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSub = _kind == RegistrationKind.subscription;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(title: Text(_title), centerTitle: true, elevation: 0),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2F7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _kindChip(
                          "ثبت اشتراک",
                          RegistrationKind.subscription,
                        ),
                      ),
                      Expanded(
                        child: _kindChip(
                          "ثبت آگهی",
                          RegistrationKind.advertisement,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (isSub) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SubscriptionTariffsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.receipt_long, size: 18),
                      label: const Text("مشاهده تعرفه‌ها و پیش‌فاکتور شفاف"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primary,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: _border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                _sectionTitle("اطلاعات متقاضی"),
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: _dec("نام و نام خانوادگی"),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? "نام را وارد کنید." : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nationalId,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: _dec("کد ملی", hint: "۱۰ رقم"),
                  validator: (v) => v == null || v.trim().length != 10
                      ? "کد ملی معتبر وارد کنید."
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: _dec("شماره همراه", hint: "۰۹xxxxxxxxx"),
                  validator: (v) {
                    final p = (v ?? "").replaceAll(RegExp(r"[^0-9۰-۹]"), "");
                    return p.length < 10
                        ? "شماره همراه معتبر وارد کنید."
                        : null;
                  },
                ),
                const SizedBox(height: 18),
                _sectionTitle("اطلاعات مدرسه"),
                TextFormField(
                  controller: _schoolName,
                  textInputAction: TextInputAction.next,
                  decoration: _dec("نام مدرسه"),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _educationLevel,
                  isExpanded: true,
                  decoration: _dec("مقطع تحصیلی"),
                  hint: const Text(
                    "انتخاب مقطع",
                    style: TextStyle(color: _hint, fontSize: 13),
                  ),
                  icon: const Icon(Icons.expand_more, color: _hint),
                  items: _levels
                      .map(
                        (l) => DropdownMenuItem<String>(
                          value: l,
                          child: Text(l),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _educationLevel = v),
                  validator: (v) =>
                      v == null || v.isEmpty ? "مقطع تحصیلی را انتخاب کنید." : null,
                ),
                const SizedBox(height: 12),
                _logoPicker(),
                const SizedBox(height: 18),
                _sectionTitle(isSub ? "توضیحات تکمیلی" : "متن آگهی"),
                TextFormField(
                  controller: _details,
                  minLines: 3,
                  maxLines: 5,
                  decoration: _dec(isSub ? "توضیحات (اختیاری)" : "متن آگهی"),
                  validator: (v) => !isSub && (v == null || v.trim().isEmpty)
                      ? "متن آگهی را وارد کنید."
                      : null,
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isLoading ? null : _submit,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline, size: 20),
                    label: Text(
                      _isLoading ? "در حال ارسال..." : "ثبت درخواست $_title",
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
