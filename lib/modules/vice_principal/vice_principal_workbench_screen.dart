import '../messages/live_event_dialog.dart';
import 'package:flutter/material.dart';
import '../../widgets/out_of_school_activity_report_dialog.dart';
import '../../widgets/shell_router.dart';

class VicePrincipalWorkbenchScreen extends StatefulWidget {
  const VicePrincipalWorkbenchScreen({Key? key}) : super(key: key);

  @override
  State<VicePrincipalWorkbenchScreen> createState() =>
      _VicePrincipalWorkbenchScreenState();
}

class _VicePrincipalWorkbenchScreenState
    extends State<VicePrincipalWorkbenchScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: ShellRouter.insideShell(context) ? null : AppBar(
          title: const Text('میز کار معاون'),
          centerTitle: true,
          bottom: TabBar(
            controller: _tabController,
            isScrollable: false,
            tabs: const [
              Tab(icon: Icon(Icons.analytics_outlined), text: 'گزارشات'),
              Tab(icon: Icon(Icons.mark_email_unread_outlined), text: 'مکاتبات'),
              Tab(icon: Icon(Icons.assignment_late_outlined), text: 'مسائل و تیکت‌ها'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            // تب ۱: گزارشات
            _buildReportsTab(),

            // تب ۲: مکاتبات
            _buildCorrespondenceTab(),

            // تب ۳: مسائل و موارد انضباطی/آموزشی
            _buildIssuesTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildActionCard(
          title: 'گزارش حضور و غیاب روزانه',
          subtitle: 'مشاهده آمار غیبت و تأخیر دانش‌آموزان',
          icon: Icons.fact_check_outlined,
          onTap: () {
            // هدایت به ماژول حضور و غیاب
          },
        ),
        _buildActionCard(
          title: 'ثبت گزارش لحظه‌ای خارج از مدرسه',
          subtitle: 'اردو، مسابقات و رویدادهای خارج از مدرسه (همراه با عکس)',
          icon: Icons.camera_alt_outlined,
          onTap: () {
            showDialog(
              context: context,
              builder: (context) => const OutOfSchoolActivityReportDialog(roleTitle: 'معاون'),
            );
          },
        ),
        _buildActionCard(title: 'ثبت گزارش زنده اردو / مسابقه', subtitle: 'ارسال سریع گزارش همراه با تصویر', icon: Icons.campaign, onTap: () { LiveEventDialog.show(context); }),
        _buildActionCard(
          title: 'گزارش عملکرد کلاسی دبیران',
          subtitle: 'لاگ فعالیت و روند ثبت نمرات و تکالیف',
          icon: Icons.history_edu_outlined,
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildCorrespondenceTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildActionCard(
          title: 'پیام‌ها و بخشنامه‌های اداری',
          subtitle: 'نامه‌های دریافتی از مدیر / اداره',
          icon: Icons.inbox_outlined,
          onTap: () {},
        ),
        _buildActionCard(
          title: 'ارسال پیام به اولیاء / معلمان',
          subtitle: 'ارسال اطلاعیه کلاسی یا انفرادی',
          icon: Icons.send_outlined,
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildIssuesTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildActionCard(
          title: 'موارد انضباطی و رفتاری',
          subtitle: 'ارجاعات معلمان و موارد نیاز به بررسی',
          icon: Icons.warning_amber_rounded,
          onTap: () {},
        ),
        _buildActionCard(
          title: 'درخواست‌ها و مرخصی‌ها',
          subtitle: 'بررسی درخواست‌های ثبت‌شده اولیا و کادر',
          icon: Icons.pending_actions_outlined,
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade50,
          child: Icon(icon, color: Colors.blue.shade800),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
