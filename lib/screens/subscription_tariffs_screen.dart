import 'package:flutter/material.dart';

import '../widgets/shell_router.dart';

/// مدل ساختار داده تعرفه اشتراک مدرسه (شفاف و بدون ابهام)
class SubscriptionTariffItem {
  final int id;
  final String title;
  final int durationDays;
  final int basePriceToman;
  final int vatTaxToman;
  final int discountToman;
  final String description;

  const SubscriptionTariffItem({
    required this.id,
    required this.title,
    required this.durationDays,
    required this.basePriceToman,
    required this.vatTaxToman,
    required this.discountToman,
    required this.description,
  });

  /// محاسبه مبلغ خالص و نهایی قابل پرداخت
  int get finalPayableAmount => basePriceToman + vatTaxToman - discountToman;
}

/// صفحه اصلی نمایش تعرفه‌های اشتراک و صدور پیش‌فاکتور شفاف
class SubscriptionTariffsScreen extends StatefulWidget {
  const SubscriptionTariffsScreen({super.key});

  @override
  State<SubscriptionTariffsScreen> createState() => _SubscriptionTariffsScreenState();
}

class _SubscriptionTariffsScreenState extends State<SubscriptionTariffsScreen> {
  // پلن‌های مصوب اشتراک با ریز ارقام شفاف مالی (پایه، مالیات، تخفیف، مبلغ کل)
  final List<SubscriptionTariffItem> _tariffs = const [
    SubscriptionTariffItem(
      id: 1,
      title: 'پلن پایه ماهانه (۳۰ روزه)',
      durationDays: 30,
      basePriceToman: 1500000,
      vatTaxToman: 150000,
      discountToman: 0,
      description: 'دسترسی کامل به سامانه و پشتیبانی پایه به مدت ۳۰ روز',
    ),
    SubscriptionTariffItem(
      id: 2,
      title: 'پلن فصلی اقتصادی (۹۰ روزه)',
      durationDays: 90,
      basePriceToman: 4200000,
      vatTaxToman: 420000,
      discountToman: 200000,
      description: 'دسترسی کامل به تمامی امکانات سامانه به همراه تخفیف فصلی ویژه',
    ),
    SubscriptionTariffItem(
      id: 3,
      title: 'پلن نیم‌سال طلایی (۱۸۰ روزه)',
      durationDays: 180,
      basePriceToman: 8000000,
      vatTaxToman: 800000,
      discountToman: 500000,
      description: 'دسترسی نامحدود مدرسه، پشتیبانی اختصاصی و تخفیف نیم‌سال تحصیلی',
    ),
    SubscriptionTariffItem(
      id: 4,
      title: 'پلن سالانه جامع (۳۶۵ روزه)',
      durationDays: 365,
      basePriceToman: 15000000,
      vatTaxToman: 1500000,
      discountToman: 1500000,
      description: 'اشتراک کامل یک‌ساله تحصیلی با بیشترین درصد تخفیف و سرور اختصاصی',
    ),
  ];

  SubscriptionTariffItem? _selectedTariff;

  @override
  void initState() {
    super.initState();
    // پیش‌فرض انتخاب اولین پلن جهت ایجاد حس شفافیت
    _selectedTariff = _tariffs.first;
  }

  /// قالب‌بندی اعداد به صورت سه رقم سه رقم
  String _formatCurrency(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write(',');
      }
    }
    return buffer.toString().split('').reversed.join('');
  }

  /// نمایش دیالوگ پیش‌فاکتور شفاف قبل از هدایت به پرداخت
  void _showProformaInvoiceModal(SubscriptionTariffItem tariff) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(Icons.receipt_long, color: Color(0xffef6c00), size: 28),
                    SizedBox(width: 8),
                    Text(
                      'پیش‌فاکتور شفاف اشتراک',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xff2d3748)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'جزئیات کامل محاسبه هزینه اشتراک قبل از پرداخت:',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                const Divider(height: 28),
                _buildInvoiceRow('عنوان پلن انتخابی:', tariff.title, isBold: true),
                _buildInvoiceRow('مدت زمان اعتبار:', '${tariff.durationDays} روز تقویمی'),
                _buildInvoiceRow('مبلغ پایه اشتراک:', '${_formatCurrency(tariff.basePriceToman)} تومان'),
                _buildInvoiceRow('مالیات بر ارزش افزوده:', '${_formatCurrency(tariff.vatTaxToman)} تومان'),
                if (tariff.discountToman > 0)
                  _buildInvoiceRow('تخفیف ویژه:', '- ${_formatCurrency(tariff.discountToman)} تومان', valueColor: Colors.red),
                const Divider(height: 28),
                _buildInvoiceRow(
                  'مبلغ کل و نهایی پرداخت:',
                  '${_formatCurrency(tariff.finalPayableAmount)} تومان',
                  isBold: true,
                  valueColor: Colors.green.shade700,
                  fontSize: 18,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xffef6c00),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('پیش‌فاکتور پلن «${tariff.title}» تایید شد. انتقال به درگاه پرداخت...'),
                        backgroundColor: const Color(0xffef6c00),
                      ),
                    );
                  },
                  icon: const Icon(Icons.payment),
                  label: const Text('تایید و ورود به درگاه پرداخت', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInvoiceRow(String label, String value, {bool isBold = false, Color? valueColor, double fontSize = 14}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: fontSize, color: Colors.grey.shade700)),
          Text(
            value,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: valueColor ?? const Color(0xff2d3748),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xfff5f7fa),
        // داخل پوستهٔ اصلی هدر ثابت هاتف هست؛ بیرون از آن هدر گرادیانی.
        appBar: ShellRouter.insideShell(context)
            ? null
            : AppBar(
                title: const Text('تعرفه‌های اشتراک و پیش‌فاکتور شفاف'),
                centerTitle: true,
                elevation: 0,
                flexibleSpace: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xffffa726), Color(0xffef6c00)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                  ),
                ),
              ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xfffff3e0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xffffb74d)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Color(0xffef6c00)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'کلیه مبالغ و کسورات قانونی و مالیاتی به‌صورت کاملاً شفاف در پیش‌فاکتور نهایی لحاظ گردیده‌اند.',
                      style: TextStyle(fontSize: 13, color: Color(0xffe65100), height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ..._tariffs.map((t) {
              final isSelected = _selectedTariff?.id == t.id;
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? const Color(0xffef6c00) : Colors.grey.shade200,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            t.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? const Color(0xffef6c00) : const Color(0xff2d3748),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xfffff3e0) : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${t.durationDays} روزه',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? const Color(0xffef6c00) : Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(t.description, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.3)),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('مبلغ کل با احتساب مالیات:', style: TextStyle(fontSize: 13, color: Colors.grey)),
                          Text(
                            '${_formatCurrency(t.finalPayableAmount)} تومان',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xff2e7d32)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xffef6c00)),
                            foregroundColor: const Color(0xffef6c00),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          onPressed: () {
                            setState(() {
                              _selectedTariff = t;
                            });
                            _showProformaInvoiceModal(t);
                          },
                          icon: const Icon(Icons.description_outlined),
                          label: const Text('مشاهده پیش‌فاکتور شفاف و پرداخت', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
