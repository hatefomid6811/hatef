import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../screens/home_screen.dart';
import '../screens/announcements_tab_screen.dart';
import '../screens/hatef_about_screen.dart';
import '../screens/profile_screen.dart';
import '../features/admin_dashboard/screens/principal_web_dashboard.dart';
import 'app_bottom_nav.dart';
import 'app_header.dart';
import 'app_drawer.dart';

class PersistentShell extends StatefulWidget {
  final ApiClient apiClient;

  const PersistentShell({
    super.key,
    required this.apiClient,
  });

  @override
  State<PersistentShell> createState() => _PersistentShellState();
}

class _PersistentShellState extends State<PersistentShell> {
  int _currentIndex = 4; // خانه پیش‌فرض

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      ProfileScreen(apiClient: widget.apiClient),
      const PrincipalDashboardShell(),
      const HatefAboutScreen(),
      AnnouncementsTabScreen(apiClient: widget.apiClient),
      const HomeScreen(),
    ];

    final safeIndex = _currentIndex.clamp(0, pages.length - 1);

    return Scaffold(
      appBar: const SchoolHeader(title: 'سامانه هوشمند هاتف'),
      drawer: const AppDrawer(userRole: 'principal'),
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: safeIndex,
        onTap: _onItemTapped,
      ),
    );
  }
}
