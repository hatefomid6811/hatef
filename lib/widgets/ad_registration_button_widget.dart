// ==============================================================================
// آیتم ۸ از چک‌لیست هاتف: ویجت «ثبت آگهی» (AdRegistrationButtonWidget)
// مسیر فایل: hatef_mobile/lib/widgets/ad_registration_button_widget.dart
// ==============================================================================

import 'package:flutter/material.dart';

import '../screens/screen_registration_subscription.dart';
import 'subscription_button_widget.dart';

/// دکمه فراخوان (CTA) با گرادیان نارنجی برای ثبت آگهی در صفحه ورود
class AdRegistrationButtonWidget extends StatelessWidget {
  const AdRegistrationButtonWidget({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'ثبت آگهی',
      child: DecoratedBox(
        decoration: BoxDecoration(
          // گرادیان نارنجی رسمی پروژه (مقرر در چک‌لیست)
          gradient: const LinearGradient(
            colors: [Color(0xffffa726), Color(0xffef6c00)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x44000000),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.campaign_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 9),
                  Text(
                    'ثبت آگهی',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/*
  ==============================================================================
  نحوه جانمایی و اتصال در صفحه ورود (hatef_mobile/lib/screens/login_screen.dart):
  در ردیف پایین روی ناحیه چمن‌ها (سمت چپ در چیدمان RTL همراه با دکمه ثبت اشتراک)
  ================================================================================

  // در بدنه Stack اصلی صفحه ورود (login_screen.dart):
  Positioned(
    left: 24,
    right: 24,
    bottom: 28,
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // آیتم ۷: ثبت اشتراک (سمت راست در RTL)
          SubscriptionButtonWidget(
            onPressed: () => _openRegistration(RegistrationKind.subscription),
          ),
          const SizedBox(width: 16),
          // آیتم ۸: ثبت آگهی (سمت چپ در RTL)
          AdRegistrationButtonWidget(
            onPressed: () => _openRegistration(RegistrationKind.advertisement),
          ),
        ],
      ),
    ),
  ),

  // تابع ناوبری مشترک به صفحه ثبت اشتراک/آگهی (ScreenRegistrationSubscription):
  void _openRegistration(RegistrationKind kind) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScreenRegistrationSubscription(initialKind: kind),
      ),
    );
  }
  ==============================================================================
*/
