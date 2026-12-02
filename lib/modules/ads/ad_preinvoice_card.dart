import "package:flutter/material.dart";
import "../../services/ad_service.dart";

/// A transparent client-side estimate; server pricing remains authoritative.
class AdPreInvoiceCard extends StatelessWidget {
  const AdPreInvoiceCard({super.key, required this.tariff, this.vatRatePercent = 0});
  final AdTariff tariff;
  final double vatRatePercent;

  @override
  Widget build(BuildContext context) {
    final subtotal = tariff.priceToman;
    final vat = (subtotal * vatRatePercent / 100).round();
    final total = subtotal + vat;
    String toman(int value) => value.toString().replaceAllMapped(
      RegExp(r"\B(?=(\d{3})+(?!\d))"), (m) => ",");
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          'Text("پیش‌فاکتور", style: Theme.of(context).textTheme.titleMedium)',          const SizedBox(height: 8),
          '_line("قیمت پایه", subtotal)',          '_line("تخفیف", 0)',          '_line("مالیات (${vatRatePercent.toStringAsFixed(2)}٪)", vat)',          const Divider(),
          '_line("مبلغ قابل پرداخت", total, bold: true)',          const SizedBox(height: 4),
          'const Text("مبلغ نهایی در زمان ثبت توسط سرور تأیید می‌شود.", style: TextStyle(fontSize: 12))',        ]),
      ),
    );
  }

  Widget _line(String label, int value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null),
      'Text("${value.toString().replaceAllMapped(RegExp(r"\B(?=(\d{3})+(?!\d))"), (m) => ",")} تومان"',        style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null),
    ]),
  );
}
