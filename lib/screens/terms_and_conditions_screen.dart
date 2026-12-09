import 'package:flutter/material.dart';

import '../widgets/subpage_layout.dart';

/// قوانین و مقررات استفاده از سامانهٔ هاتف.
///
/// متن ثابت و آفلاین است تا در همهٔ نسخه‌ها بدون شبکه هم قابل مطالعه باشد.
class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  static const List<(String, String)> _sections = [
    (
      '۱. پذیرش قوانین',
      'با ورود به سامانهٔ هاتف و استفاده از خدمات آن، شما می‌پذیرید که این قوانین را '
          'خوانده‌اید و به آن‌ها پایبند هستید. در صورت عدم پذیرش، لطفاً از سامانه '
          'استفاده نکنید.'
    ),
    (
      '۲. حساب کاربری',
      'نام کاربری و رمز یک‌بارمصرف مخصوص خود شماست و مسئولیت حفظ آن بر عهدهٔ شماست. '
          'هر فعالیتی که با حساب شما انجام شود، به نام شما ثبت می‌شود. در صورت '
          'مشاهدهٔ ورود مشکوک، فوراً به مدیر مدرسه اطلاع دهید.'
    ),
    (
      '۳. حریم خصوصی و داده‌ها',
      'اطلاعات هویتی، تحصیلی و تصاویر ارسالی شما فقط برای ارائهٔ خدمات آموزشی مدرسه '
          'استفاده می‌شود و در اختیار اشخاص ثالث قرار نمی‌گیرد. داده‌ها روی سرورهای '
          'داخل کشور و با دسترسی مبتنی بر نقش نگهداری می‌شوند.'
    ),
    (
      '۴. محتوای کاربران',
      'مسئولیت درست بودن، قانونی بودن و رعایت شئونات در محتوای منتشرشده (پیام، تکلیف، '
          'نشریه، تصویر) بر عهدهٔ کاربر است. انتشار محتوای توهین‌آمیز، غیرقانونی یا '
          'نقض حق مؤلف ممنوع است و منجر به محدودیت دسترسی می‌شود.'
    ),
    (
      '۵. استفادهٔ منصفانه',
      'تلاش برای نفوذ، استخراج انبوه داده، مهندسی معکوس، یا اخلال در سرویس ممنوع است. '
          'سامانه حق تعلیق حساب‌های متخلف را برای خود محفوظ می‌دارد.'
    ),
    (
      '۶. اشتراک و پرداخت',
      'دورهٔ اعتبار اشتراک مدرسه بر اساس تعرفهٔ خریداری‌شده است. پس از پایان دوره، '
          'دسترسی به بخش‌های ویژه محدود می‌شود. مبالغ پرداختی بازگشت‌پذیر نیست مگر '
          'در مواردی که قانون یا توافق کتبی پیش‌بینی کرده باشد.'
    ),
    (
      '۷. تغییر قوانین',
      'هاتف می‌تواند این قوانین را به‌روزرسانی کند. نسخهٔ معتبر همیشه آخرین نسخهٔ '
          'منتشرشده در همین صفحه است و استفادهٔ پس از به‌روزرسانی به معنی پذیرش '
          'نسخهٔ جدید است.'
    ),
    (
      '۸. پشتیبانی',
      'برای هر پرسش یا اعتراض، از بخش «پشتیبانی و تیکت‌ها» در منوی برنامه استفاده '
          'کنید. پاسخ‌گویی در روزهای کاری انجام می‌شود.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SubpageLayout(
      title: 'قوانین و مقررات',
      showAppBar: false,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.gavel_outlined,
                    color: theme.colorScheme.onPrimaryContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'آخرین به‌روزرسانی: آذر ۱۴۰۵ — نسخهٔ ۱٫۰',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final (title, body) in _sections) ...[
            Text(
              title,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.9),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
