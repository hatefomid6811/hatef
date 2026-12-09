import 'package:flutter/material.dart';
import '../features/admin_dashboard/screens/principal_web_dashboard.dart';

class AppDrawer extends StatelessWidget {
  /// نقش خام کاربر از بک‌اند (principal / manager / staff / student / parent).
  final String userRole;

  const AppDrawer({Key? key, required this.userRole}) : super(key: key);

  /// نقش‌های دارای دسترسی به میز کار مدیر.
  static const Set<String> _adminRoles = {
    'principal',
    'manager',
    'admin',
    'school_admin',
    'staff',
    'modir',
  };

  bool get _isAdmin => _adminRoles.contains(userRole.trim().toLowerCase());

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.school, size: 35, color: Colors.blue),
                ),
                SizedBox(height: 10),
                Text(
                  'سامانه هوشمند هاتف',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('صفحه اصلی'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          if (_isAdmin) ...[
            const Divider(),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text('بخش مدیریت کلان', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard, color: Colors.indigo),
              title: const Text('میز کار مدیر (و تنظیمات اسکین کاشی‌ها)'),
              subtitle: const Text('مدیریت آیکون‌ها و پوسته‌های ۱۳گانه', style: TextStyle(fontSize: 12)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PrincipalWebDashboard(initialTab: 'tile_skins')),
                );
              },
            ),
          ],
          ListTile(
            leading: const Icon(Icons.message),
            title: const Text('پیام‌ها و گفتگوها'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
