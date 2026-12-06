// ==============================================================================
// صفحه «ثبت اشتراک مدرسه» — فرم مستقل (جدا از ثبت آگهی)
// مسیر فایل: hatef_mobile/lib/screens/subscription_registration_screen.dart
// ------------------------------------------------------------------------------
// انتخاب استان/شهر با Modal Bottom Sheet (ارتفاع ۶۰٪) + جستجوی زنده،
// به‌جای Dropdown سنتی — مطابق استاندارد اپلیکیشن‌های دیجی‌کالا/اسنپ.
// ==============================================================================

import 'package:flutter/material.dart';

import '../data/iran_locations.dart';
import '../services/api_client.dart';

const Color _kPrimary = Color(0xFF0B5B3B);
const Color _kBg = Color(0xFFF8FAFC);
const Color _kInk = Color(0xFF111827);
const Color _kMuted = Color(0xFF6B7280);

class SubscriptionRegistrationScreen extends StatefulWidget {
  const SubscriptionRegistrationScreen({super.key});

  @override
  State<SubscriptionRegistrationScreen> createState() =>
      _SubscriptionRegistrationScreenState();
}

class _SubscriptionRegistrationScreenState
    extends State<SubscriptionRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _schoolNameController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _referralController = TextEditingController();
  final _detailsController = TextEditingController();

  String? _selectedProvince;
  String? _selectedCity;
  bool _busy = false;

  @override
  void dispose() {
    _schoolNameController.dispose();
    _fullNameController.dispose();
    _nationalIdController.dispose();
    _phoneController.dispose();
    _referralController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _pickProvince() async {
    final value = await _showPickerSheet(
      title: 'انتخاب استان',
      searchHint: 'جستجوی استان…',
      items: iranProvinces,
      selected: _selectedProvince,
    );
    if (value == null || !mounted) return;
    setState(() {
      _selectedProvince = value;
      _selectedCity = null;
    });
  }

  Future<void> _pickCity() async {
    if (_selectedProvince == null) {
      _snack('ابتدا استان را انتخاب کنید.', false);
      return;
    }
    final cities = iranProvinceCities[_selectedProvince!] ?? const <String>[];
    final value = await _showPickerSheet(
      title: 'انتخاب شهر — $_selectedProvince',
      searchHint: 'جستجوی شهر…',
      items: cities,
      selected: _selectedCity,
    );
    if (value == null || !mounted) return;
    setState(() => _selectedCity = value);
  }

  Future<String?> _showPickerSheet({
    required String title,
    required String searchHint,
    required List<String> items,
    String? selected,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.45),
      builder: (_) => _PickerSheet(
        title: title,
        searchHint: searchHint,
        items: items,
        selected: selected,
      ),
    );
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    if (_selectedProvince == null || _selectedCity == null) {
      _snack('لطفاً استان و شهر مدرسه را انتخاب کنید.', false);
      return;
    }

    setState(() => _busy = true);
    final ok = await ApiClient.instance.submitSubscriptionRequest(
      applicantName: _fullNameController.text.trim(),
      nationalId: _nationalIdController.text.trim(),
      mobile: _phoneController.text.trim(),
      schoolName: _schoolNameController.text.trim(),
      kind: 'subscription',
      province: _selectedProvince,
      city: _selectedCity,
      details: _detailsController.text.trim().isEmpty
          ? null
          : _detailsController.text.trim(),
      referralCode: _referralController.text.trim().isEmpty
          ? null
          : _referralController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      _snack('درخواست اشتراک با موفقیت ثبت شد. کارشناسان هاتف با شما تماس می‌گیرند.', true);
      _formKey.currentState!.reset();
      setState(() {
        _selectedProvince = null;
        _selectedCity = null;
      });
    } else {
      _snack('ثبت درخواست ناموفق بود؛ اتصال اینترنت و اطلاعات را بررسی کنید.', false);
    }
  }

  void _snack(String text, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: success ? _kPrimary : Colors.red.shade700,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
          title: const Text('ثبت اشتراک مدرسه'),
          backgroundColor: _kPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
              children: [
                _Header(
                  icon: Icons.workspace_premium_rounded,
                  color: _kPrimary,
                  title: 'اشتراک سامانه هاتف',
                  subtitle:
                      'پس از ثبت این فرم، کارشناسان ما برای فعال‌سازی پنل مدرسه و تعیین سطح اشتراک با شما تماس می‌گیرند.',
                ),
                const SizedBox(height: 18),
                _SectionTitle('اطلاعات مدرسه'),
                _field(
                  controller: _schoolNameController,
                  label: 'نام مدرسه',
                  icon: Icons.school_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'نام مدرسه الزامی است.'
                      : null,
                ),
                const SizedBox(height: 14),
                _pickerField(
                  label: 'استان',
                  icon: Icons.location_city_rounded,
                  value: _selectedProvince,
                  hint: 'انتخاب استان',
                  onTap: _pickProvince,
                ),
                const SizedBox(height: 14),
                _pickerField(
                  label: 'شهر',
                  icon: Icons.map_rounded,
                  value: _selectedCity,
                  hint: _selectedProvince == null
                      ? 'ابتدا استان را انتخاب کنید'
                      : 'انتخاب شهر',
                  onTap: _pickCity,
                  enabled: _selectedProvince != null,
                ),
                const SizedBox(height: 22),
                _SectionTitle('اطلاعات متقاضی'),
                _field(
                  controller: _fullNameController,
                  label: 'نام و نام خانوادگی',
                  icon: Icons.person_rounded,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'نام و نام خانوادگی الزامی است.'
                      : null,
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _nationalIdController,
                  label: 'کد ملی (۱۰ رقم)',
                  icon: Icons.badge_rounded,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.length != 10) return 'کد ملی باید دقیقاً ۱۰ رقم باشد.';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _phoneController,
                  label: 'شماره همراه',
                  icon: Icons.phone_android_rounded,
                  keyboardType: TextInputType.phone,
                  maxLength: 11,
                  validator: (v) {
                    final s = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    if (s.length != 11 || !s.startsWith('09')) {
                      return 'شماره همراه باید ۱۱ رقم و با ۰۹ شروع شود.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _referralController,
                  label: 'کد معرف (اختیاری)',
                  icon: Icons.card_giftcard_rounded,
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isNotEmpty && s.length < 4) return 'کد معرف نامعتبر است.';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                _field(
                  controller: _detailsController,
                  label: 'توضیحات تکمیلی (اختیاری)',
                  icon: Icons.notes_rounded,
                  maxLines: 4,
                ),
                const SizedBox(height: 26),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _kPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _busy ? null : _submit,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      _busy ? 'در حال ارسال…' : 'ثبت درخواست اشتراک',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const _FooterNote(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kPrimary, width: 1.4),
        ),
      );

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int? maxLength,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      maxLines: maxLines,
      validator: validator,
      decoration: _decoration(label, icon).copyWith(
        counterText: '',
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }

  /// فیلد انتخاب استان/شهر — ظاهر یکسان با TextField، رفتار Bottom Sheet.
  Widget _pickerField({
    required String label,
    required IconData icon,
    required String? value,
    required String hint,
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        isEmpty: value == null,
        decoration: _decoration(label, icon).copyWith(
          suffixIcon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: enabled ? _kMuted : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          value ?? hint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: value == null ? FontWeight.w400 : FontWeight.w700,
            color: value == null
                ? (enabled ? const Color(0xFF9CA3AF) : const Color(0xFFBFC7D1))
                : _kInk,
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------------
// شیت انتخاب استان/شهر: ارتفاع ۶۰٪، گوشه‌های گرد، جستجوی زنده، تیک انتخاب فعلی
// ------------------------------------------------------------------------------
class _PickerSheet extends StatefulWidget {
  const _PickerSheet({
    required this.title,
    required this.searchHint,
    required this.items,
    this.selected,
  });

  final String title;
  final String searchHint;
  final List<String> items;
  final String? selected;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  final _searchController = TextEditingController();
  late List<String> _filtered = widget.items;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    final q = query.trim();
    setState(() {
      _filtered = q.isEmpty
          ? widget.items
          : widget.items
              .where((e) => e.contains(q) || e.replaceAll('‌', '').contains(q))
              .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.6;
    final keyboard = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Container(
        height: height,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: _kInk,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: _kMuted),
                    tooltip: 'بستن',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearch,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: widget.searchHint,
                  hintStyle: const TextStyle(fontSize: 13.5, color: Color(0xFF9CA3AF)),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: _kMuted),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'موردی پیدا نشد.',
                        style: TextStyle(fontSize: 13.5, color: _kMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 16),
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        thickness: 0.6,
                        color: Color(0xFFF1F5F9),
                      ),
                      itemBuilder: (context, index) {
                        final item = _filtered[index];
                        final isSelected = item == widget.selected;
                        return ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          title: Text(
                            item,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  isSelected ? FontWeight.w800 : FontWeight.w500,
                              color: isSelected ? _kPrimary : _kInk,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle_rounded,
                                  size: 20, color: _kPrimary)
                              : null,
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// یادداشت پایانی فرم — شفاف‌سازی مراحل بعد از ثبت درخواست.
class _FooterNote extends StatelessWidget {
  const _FooterNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: _kMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'اطلاعات شما فقط برای بررسی درخواست اشتراک استفاده می‌شود. '
              'پس از ثبت، کد پیگیری از طریق پیامک برای شما ارسال خواهد شد.',
              style: const TextStyle(
                fontSize: 12,
                height: 1.8,
                color: Color(0xFF4B5563),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.7,
                    color: Color(0xFF4B5563),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: _kInk,
        ),
      ),
    );
  }
}
