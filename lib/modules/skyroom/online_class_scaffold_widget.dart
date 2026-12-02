// ==============================================================================
// پارت دوم: اسکلت‌بندی ساختار صفحه، سربرگ و نوار اطلاعیه (Scaffold, Header & Ticker)
// نسخه اصلاح‌شده و سازگار با معماری پروژه هاتف (Hatef NDB)
// ==============================================================================

import 'package:flutter/material.dart';
import '../../widgets/app_header.dart';

class OnlineClassScaffoldWidget extends StatelessWidget {
  const OnlineClassScaffoldWidget({
    Key? key,
    required this.bodyContent,
    this.title = 'کلاس آنلاین و جلسات زنده',
  }) : super(key: key);

  final Widget bodyContent;
  final String title;

  @override
  Widget build(BuildContext context) {
    // طراحی پوسته استاندارد و فیکس هاتف با استفاده از SchoolHeader (یا alias آن AppHeader)
    // توجه: SchoolHeader خودش به صورت خودکار از تیکر (Ticker) و پوسته مدرسه (SchoolSkin) پشتیبانی می‌کند.
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: SchoolHeader(
        title: title,
        onSupportTap: () {
          // مدیریت کلید میانبر پشتیبانی سربرگ در صفحه کلاس آنلاین
        },
      ),
      body: SafeArea(
        child: bodyContent,
      ),
    );
  }
}
