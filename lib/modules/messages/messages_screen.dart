import 'package:flutter/material.dart';
import 'sports_group_create_screen.dart';

// زمینه پیام‌رسان با واترمارک کم‌رنگ.
Widget buildChatBackground(BuildContext context, Widget child) {
  final isDarkMode = Theme.of(context).brightness == Brightness.dark;

  return Container(
    decoration: BoxDecoration(
      color: isDarkMode ? const Color(0xFF121212) : const Color(0xFFF4F6F8),
      image: DecorationImage(
        image: const AssetImage('assets/images/hatef_logo.webp'),
        repeat: ImageRepeat.repeat,
        colorFilter: ColorFilter.mode(
          Colors.white.withOpacity(isDarkMode ? 0.02 : 0.04),
          BlendMode.dstIn,
        ),
      ),
    ),
    child: child,
  );
}

/// میانبر ساخت گروه یا کانال ورزشی؛ در سربرگ صفحه پیام‌ها قرار می‌گیرد.
Widget buildSportsTeacherGroupActionCard(BuildContext context) {
  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF0F172A),
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2)),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (context) => const SportsGroupCreateScreen()));
          },
          icon: const Icon(Icons.group_add, color: Colors.white, size: 20),
          label: const Text('ساخت گروه/کانال ورزشی', style: TextStyle(color: Colors.white, fontSize: 13)),
        ),
        const Text('میز کار دبیر ورزش', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    ),
  );
}
