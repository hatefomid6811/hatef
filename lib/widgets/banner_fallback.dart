import 'package:flutter/material.dart';

/// نمایش محلی بنرهای صفحه خانه تا زمانی که بنر سروری ثبت نشده است.
/// به‌محض اینکه برای جایگاه، بنر فعالی از سرور بیاید، این ویجت کنار می‌رود.
class BannerFallback extends StatelessWidget {
  const BannerFallback({super.key, required this.slot});

  final String slot;

  static const Map<String, String> _assets = <String, String>{
    'circle_1': 'assets/images/banners/circle_1.jpg',
    'circle_2': 'assets/images/banners/circle_2.webp',
    'circle_3': 'assets/images/banners/circle_3.webp',
    'rectangle_1': 'assets/images/banners/circle_4.jpg',
    'rectangle_2': 'assets/images/banners/circle_5.jpg',
  };

  bool get _isCircle => slot.startsWith('circle_');

  @override
  Widget build(BuildContext context) {
    final String? path = _assets[slot];
    if (path == null) {
      return const SizedBox.shrink();
    }

    final Widget image = Image.asset(
      path,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
          const ColoredBox(
        color: Color(0xFFEEEEEE),
        child: Center(child: Icon(Icons.image_not_supported_outlined)),
      ),
    );

    return SizedBox(
      height: _isCircle ? 132 : 168,
      child: _isCircle
          ? ClipOval(child: image)
          : ClipRRect(borderRadius: BorderRadius.circular(12), child: image),
    );
  }
}
