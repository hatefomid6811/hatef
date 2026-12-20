import 'konkur_profile.dart';

class Need {
  const Need(this.topic, this.activity, this.minutes, this.reason,
      {this.earliest, this.deadline, this.afterTopic});
  final String topic, reason;
  final Activity activity;
  final int minutes;
  final DateTime? earliest, deadline;
  final String? afterTopic;
}

Need nextNeed(Feedback feedback, {String? prerequisite, bool covered = true}) {
  final old = feedback.session;
  final activity = covered ? old.activity : Activity.study;
  switch (feedback.result) {
    case Result.noTime:
      return Need(
          old.topic,
          activity,
          old.minutes > 15
              ? 15
              : old.minutes > 10
                  ? 10
                  : old.minutes,
          'وقت کم بود؛ یک نوبت کوتاه برای جبران.',
          deadline: old.deadline);
    case Result.confused:
      return Need(
          prerequisite ?? old.topic,
          covered ? Activity.workedExample : Activity.study,
          20,
          covered
              ? 'مبحث جا نیفتاده؛ اول پیش‌نیاز یا مثال حل‌شده، بعد تلاش دوباره.'
              : 'مبحث جا نیفتاده؛ مثال کتاب یا توضیح معلم را مرور کن. تمرین تخصصی در هاتف موجود نیست.',
          deadline: old.deadline);
    case Result.independent:
      if (activity == Activity.study) {
        return Need(old.topic, Activity.study, 15,
            'مطالعه ثبت شد؛ برای مرور از منبع خودت استفاده کن. هاتف تسلط را ارزیابی نکرده است.',
            earliest: dayOf(feedback.at, 2));
      }
      if (activity == Activity.test &&
          (feedback.total == 0 || feedback.correct != feedback.total)) {
        return Need(old.topic, Activity.workedExample, 15,
            'همهٔ تست‌ها درست نبود؛ پاسخ و دلیل اشتباه را بررسی کن.',
            deadline: old.deadline);
      }
      return Need(
          old.topic,
          Activity.recall,
          15,
          activity == Activity.test
              ? 'همهٔ پاسخ‌های تمرین درست بود؛ مرور فاصله‌دار را انجام بده.'
              : 'طبق خودارزیابی، تمرین را مستقل انجام دادی؛ یک مرور فاصله‌دار انجام بده.',
          earliest: dayOf(feedback.at, 2));
  }
}
