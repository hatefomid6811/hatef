import 'package:flutter/material.dart';

/// یک بخش از راهنمای استفاده.
class GuideSection {
  const GuideSection({
    required this.title,
    required this.icon,
    required this.steps,
  });

  final String title;
  final IconData icon;
  final List<String> steps;
}

/// مخزن راهنمای استفادهٔ هاتف (شش بخش).
class HatefGuidesRepository {
  const HatefGuidesRepository._();

  static const List<GuideSection> sections = <GuideSection>[
    GuideSection(
      title: 'ورود به سامانه',
      icon: Icons.login_outlined,
      steps: [
        'شمارهٔ موبایل ثبت‌شده در مدرسه را وارد کنید.',
        'کد یک‌بارمصرف پنج‌رقمی پیامک‌شده را در کادر ورود بنویسید.',
        'کد تا پنج دقیقه معتبر است؛ در صورت انقضا دوباره درخواست دهید.',
      ],
    ),
    GuideSection(
      title: 'انتخاب مدرسه',
      icon: Icons.apartment_outlined,
      steps: [
        'از منوی همبرگری گزینهٔ «مدیریت مدارس من» را بزنید.',
        'مدرسهٔ مورد نظر را از فهرست انتخاب کنید.',
        'پس از تغییر، هدر و محتوای برنامه با مدرسهٔ جدید به‌روز می‌شود.',
      ],
    ),
    GuideSection(
      title: 'اعلانات و خبر فوری',
      icon: Icons.campaign_outlined,
      steps: [
        'اعلانات مدرسه در کاشی «اعلانات و اخبار» قرار دارد.',
        'برای دیدن خبر فوری، دکمهٔ دوم از راست در نوار پایین را لمس کنید.',
        'تا وقتی خبر تازه دیده نشده، آیکون هشدار می‌دهد.',
      ],
    ),
    GuideSection(
      title: 'آموزش و تکالیف',
      icon: Icons.menu_book_outlined,
      steps: [
        'تکالیف هر درس در کاشی «آموزش و تکالیف» فهرست می‌شود.',
        'برای ارسال پاسخ، فایل یا متن خود را در صفحهٔ تکلیف بارگذاری کنید.',
        'وضعیت تحویل و نمرهٔ ثبت‌شده در همان صفحه نمایش داده می‌شود.',
      ],
    ),
    GuideSection(
      title: 'پیام‌ها و گفتگو',
      icon: Icons.chat_bubble_outline,
      steps: [
        'گفتگوهای گروهی و خصوصی در کاشی «پیام‌ها» است.',
        'برای ارسال پیام، متن را بنویسید و دکمهٔ ارسال را بزنید.',
        'پیام‌های خوانده‌نشده با نشانگر رنگی مشخص می‌شوند.',
      ],
    ),
    GuideSection(
      title: 'پشتیبانی و تیکت',
      icon: Icons.support_agent_outlined,
      steps: [
        'از منوی همبرگری «پشتیبانی و تیکت‌ها» را انتخاب کنید.',
        'با دکمهٔ ثبت تیکت، موضوع و توضیح مشکل را وارد کنید.',
        'وضعیت تیکت (باز، در حال بررسی، حل‌شده) در همان فهرست دیده می‌شود.',
      ],
    ),
  ];
}

/// نمایش راهنمای استفاده در یک شیت پایین‌کشیدنی.
Future<void> showGuideBottomSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              Text(
                'راهنمای استفاده از هاتف',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'شش گام کوتاه برای کار با بخش‌های اصلی برنامه',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 16),
              for (final section in HatefGuidesRepository.sections)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 0,
                  color: theme.colorScheme.surfaceContainerHighest
                      .withOpacity(0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(section.icon,
                                color: theme.colorScheme.primary, size: 22),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                section.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < section.steps.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${i + 1}. ',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    section.steps[i],
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(height: 1.7),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
