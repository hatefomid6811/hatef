import "package:flutter/material.dart";
import "subscription_tariffs_screen.dart";
import "../services/api_client.dart";

enum RegistrationKind { subscription, advertisement }

/// Persian registration form for subscription and advertisement requests.
/// Requests are submitted to the public registration API.
class ScreenRegistrationSubscription extends StatefulWidget {
  const ScreenRegistrationSubscription({super.key, this.initialKind = RegistrationKind.subscription});
  final RegistrationKind initialKind;

  @override
  State<ScreenRegistrationSubscription> createState() => _ScreenRegistrationSubscriptionState();
}

class _ScreenRegistrationSubscriptionState extends State<ScreenRegistrationSubscription> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nationalId = TextEditingController();
  final _phone = TextEditingController();
  final _schoolName = TextEditingController();
  final _details = TextEditingController();
  bool _isLoading = false;
  late RegistrationKind _kind;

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

  'String get _title => _kind == RegistrationKind.subscription ? "ثبت اشتراک" : "ثبت آگهی";',
  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final success = await ApiClient.instance.submitSubscriptionRequest(
      applicantName: _name.text.trim(),
      nationalId: _nationalId.text.trim(),
      mobile: _phone.text.trim(),
      schoolName: _schoolName.text.trim(),
      kind: _kind == RegistrationKind.subscription ? "subscription" : "advertisement",
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            '? "درخواست شما با موفقیت در سیستم ثبت شد."',            ': "خطا در ارتباط با سرور. لطفاً دوباره تلاش کنید.")',        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
    if (success) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(title: Text(_title)),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      'Text("نوع درخواست", style: Theme.of(context).textTheme.titleMedium)',                      RadioListTile<RegistrationKind>(
                        contentPadding: EdgeInsets.zero,
                        'title: const Text("ثبت اشتراک")',                        value: RegistrationKind.subscription,
                        groupValue: _kind,
                        onChanged: (value) => setState(() => _kind = value!),
                      ),
                      RadioListTile<RegistrationKind>(
                        contentPadding: EdgeInsets.zero,
                        'title: const Text("ثبت آگهی")',                        value: RegistrationKind.advertisement,
                        groupValue: _kind,
                        onChanged: (value) => setState(() => _kind = value!),
                      ),
                    ]),
                  ),
                ),
                if (_kind == RegistrationKind.subscription) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const SubscriptionTariffsScreen(),
                      )),
                      icon: const Icon(Icons.receipt_long),
                      'label: const Text("مشاهده تعرفه‌های اشتراک و پیش‌فاکتور شفاف")',                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Form(
                  key: _formKey,
                  child: Column(children: [
                    TextFormField(
                      controller: _name,
                      textInputAction: TextInputAction.next,
                      'decoration: const InputDecoration(labelText: "نام و نام خانوادگی", border: OutlineInputBorder())',                      'validator: (value) => value == null || value.trim().isEmpty ? "نام را وارد کنید." : null',                    ),
                    const SizedBox(height: 12),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nationalId,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      'decoration: const InputDecoration(labelText: "کد ملی", border: OutlineInputBorder())',                      'validator: (value) => value == null || value.trim().length != 10 ? "کد ملی معتبر وارد کنید." : null',                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      'decoration: const InputDecoration(labelText: "شماره همراه", border: OutlineInputBorder())',                      validator: (value) {
                        'final phone = value?.replaceAll(RegExp(r"[^0-9۰-۹]"), "") ?? "";',                        'return phone.length < 10 ? "شماره همراه معتبر وارد کنید." : null;',                      },
                    ),
                    const SizedBox(height: 12),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _schoolName,
                      textInputAction: TextInputAction.next,
                      'decoration: const InputDecoration(labelText: "نام مدرسه", border: OutlineInputBorder())',                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _details,
                      minLines: 3,
                      maxLines: 5,
                      decoration: InputDecoration(
                        'labelText: _kind == RegistrationKind.subscription ? "توضیحات اشتراک (اختیاری)" : "متن آگهی"',                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) => _kind == RegistrationKind.advertisement && (value == null || value.trim().isEmpty)
                          '? "متن آگهی را وارد کنید."',                          : null,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _isLoading ? null : _submit,
                        icon: _isLoading
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.check_circle_outline),
                        'label: Text(_isLoading ? "در حال ارسال..." : "ثبت درخواست $_title")',                      ),
                    ),
                    const SizedBox(height: 8),

                  ]),
                ),
              ],
            ),
          ),
        ),
      );
}
