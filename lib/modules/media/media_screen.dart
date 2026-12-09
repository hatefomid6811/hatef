import 'package:flutter/material.dart';


import 'digital_magazine_screen.dart';
import 'gallery_detail_screen.dart';
import '../../widgets/app_header.dart';


class MediaScreen extends StatelessWidget {
  const MediaScreen({super.key});


  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: const SchoolHeader(title: 'رسانه و نشریه'),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _MediaMenuTile(
              icon: Icons.photo_library_outlined,
              title: 'گالری تصاویر',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GalleryDetailScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            _MediaMenuTile(
              icon: Icons.menu_book_outlined,
              title: 'نشریه دیجیتال',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DigitalMagazineScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      );
}


class _MediaMenuTile extends StatelessWidget {
  const _MediaMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });


  final IconData icon;
  final String title;
  final VoidCallback onTap;


  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Icon(icon),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
