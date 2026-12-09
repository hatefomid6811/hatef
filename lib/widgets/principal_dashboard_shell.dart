import 'package:flutter/material.dart';

import '../services/api_client.dart';

class PrincipalDashboardShell extends StatelessWidget {
  const PrincipalDashboardShell({super.key});

  @override
  Widget build(BuildContext context) {
    // هدر ثابت مدرسه در PersistentShell است؛ اینجا AppBar تکراری نمی‌گذاریم.
    return Scaffold(
      body: FutureBuilder<dynamic>(
        future: ApiClient.instance.authorizedSchools(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('خطا: ${snapshot.error}'));
          }
          final data = snapshot.data;
          final items = data is List ? data : const <dynamic>[];
          if (items.isEmpty) {
            return const Center(child: Text('مدرسه‌ای برای این حساب ثبت نشده است.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final item = items[i];
              final name = item is Map
                  ? (item['name'] ?? item['title'] ?? item['school_name'] ?? '')
                  : item;
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.school),
                  title: Text(name.toString()),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
