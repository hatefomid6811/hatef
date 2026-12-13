import 'package:flutter/material.dart';

import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_header.dart';
import '../support/support_screen.dart';
import 'digital_magazine_screen.dart';
import 'gallery_detail_screen.dart';
import 'podcast_screen.dart';
import 'wall_newspaper_screen.dart';

/// رسانه و نشریه
///
/// چهار بخش: گالری تصاویر، روزنامه دیواری، نشریه دیجیتال، پادکست.
class MediaScreen extends StatelessWidget {
  const MediaScreen({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? theme.scaffoldBackgroundColor : const Color(0xFFF5F6F8),
      appBar: SchoolHeader(
        title: 'رسانه و نشریه',
        onSupportTap: () => _open(context, const SupportScreen()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _MediaMenuTile(
            icon: Icons.photo_library_outlined,
            title: 'گالری تصاویر',
            subtitle: 'تصاویر رویدادها و برنامه‌های مدرسه',
            gradient: const <Color>[Color(0xFF4F46E5), Color(0xFF7C3AED)],
            onTap: () => _open(context, const GalleryDetailScreen()),
          ),
          const SizedBox(height: 10),
          _MediaMenuTile(
            icon: Icons.newspaper_outlined,
            title: 'روزنامه دیواری',
            subtitle: 'آخرین شماره و آرشیو روزنامه‌های دیواری',
            gradient: const <Color>[Color(0xFF0E7490), Color(0xFF059669)],
            onTap: () => _open(context, const WallNewspaperScreen()),
          ),
          const SizedBox(height: 10),
          _MediaMenuTile(
            icon: Icons.menu_book_outlined,
            title: 'نشریه دیجیتال',
            subtitle: 'مطالعهٔ صفحه‌به‌صفحهٔ نشریه مدرسه',
            gradient: const <Color>[Color(0xFFB45309), Color(0xFFD97706)],
            onTap: () => _open(context, const DigitalMagazineScreen()),
          ),
          const SizedBox(height: 10),
          _MediaMenuTile(
            icon: Icons.podcasts_outlined,
            title: 'پادکست',
            subtitle: 'شنیدن اپیزودهای صوتی مدرسه',
            gradient: const <Color>[Color(0xFFBE123C), Color(0xFFE11D48)],
            onTap: () => _open(context, const PodcastScreen()),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 4,
        onTap: (_) => Navigator.of(context).maybePop(),
      ),
    );
  }
}

class _MediaMenuTile extends StatelessWidget {
  const _MediaMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: isDark ? theme.colorScheme.surface : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white12 : const Color(0xFFE8EDF3),
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: gradient,
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_left_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
