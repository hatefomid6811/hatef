import 'package:flutter/material.dart';

import '../../services/api_client.dart';

class GalleryDetailScreen extends StatefulWidget {
  const GalleryDetailScreen({super.key});

  @override
  State<GalleryDetailScreen> createState() => _GalleryDetailScreenState();
}

class _GalleryDetailScreenState extends State<GalleryDetailScreen> {
  static const _background = Color(0xFF080711);

  static const List<Color> _frameColors = [
    Color(0xFFFF27C8), // صورتی
    Color(0xFFFFD52A), // زرد
    Color(0xFF27CFFF), // آبی
  ];

  late Future<List<_GalleryPhoto>> _photosFuture;

  @override
  void initState() {
    super.initState();
    _photosFuture = _loadPhotos();
  }

  Future<List<_GalleryPhoto>> _loadPhotos() async {
    final apiClient = ApiClient();
    final response = await apiClient.get('/api/v1/gallery/');

    // پشتیبانی از پاسخ صفحه‌بندی‌شدهٔ DRF و پاسخ آرایه‌ای.
    final List<dynamic> items;
    if (response is List) {
      items = response;
    } else if (response is Map && response['results'] is List) {
      items = response['results'] as List<dynamic>;
    } else {
      return const [];
    }

    return items
        .whereType<Map>()
        .map((item) => _GalleryPhoto.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .where((photo) => photo.imageUrl.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> _reload() async {
    setState(() {
      _photosFuture = _loadPhotos();
    });
    await _photosFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.topCenter,
                    radius: 1.15,
                    colors: [
                      const Color(0xFF211126),
                      _background,
                      _background,
                    ],
                  ),
                ),
              ),
            ),
            FutureBuilder<List<_GalleryPhoto>>(
              future: _photosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFFF27C8),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return _StatusView(
                    icon: Icons.cloud_off_outlined,
                    message: 'بارگذاری تصاویر گالری انجام نشد.',
                    actionLabel: 'تلاش دوباره',
                    onAction: _reload,
                  );
                }

                final photos = snapshot.data ?? const <_GalleryPhoto>[];
                if (photos.isEmpty) {
                  return _StatusView(
                    icon: Icons.photo_library_outlined,
                    message: 'هنوز تصویری برای گالری این مدرسه ثبت نشده است.',
                    actionLabel: 'بارگذاری دوباره',
                    onAction: _reload,
                  );
                }

                return _GalleryList(photos: photos);
              },
            ),

            // دکمهٔ بستن؛ صفحهٔ قبلی همان صفحهٔ رسانه است.
            Positioned(
              top: 10,
              right: 12,
              child: _NeonCloseButton(
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryList extends StatelessWidget {
  const _GalleryList({required this.photos});

  final List<_GalleryPhoto> photos;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 58)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
          sliver: SliverList.separated(
            itemCount: photos.length,
            separatorBuilder: (_, __) => const SizedBox(height: 25),
            itemBuilder: (context, index) {
              final photo = photos[index];
              final color = _GalleryDetailScreenState._frameColors[
                  index % _GalleryDetailScreenState._frameColors.length];

              return _NeonPhotoCard(
                photo: photo,
                color: color,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _NeonPhotoCard extends StatelessWidget {
  const _NeonPhotoCard({
    required this.photo,
    required this.color,
  });

  final _GalleryPhoto photo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: color, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.48),
            blurRadius: 20,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: color.withOpacity(0.20),
            blurRadius: 38,
            spreadRadius: 5,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 0.92,
              child: Image.network(
                photo.imageUrl,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF11101A),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 46,
                  ),
                ),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: const Color(0xFF11101A),
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(
                      color: Color(0xFFFF27C8),
                      strokeWidth: 2,
                    ),
                  );
                },
              ),
            ),
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF100D19),
                border: Border(
                  top: BorderSide(color: color.withOpacity(0.72)),
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.22),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: Text(
                photo.title.isEmpty ? 'بدون عنوان' : photo.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NeonCloseButton extends StatelessWidget {
  const _NeonCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFFB94BFF);

    return Material(
      color: const Color(0xDD100D19),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: purple, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: purple.withOpacity(0.48),
                blurRadius: 14,
              ),
            ],
          ),
          child: const Icon(Icons.close, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _StatusView extends StatelessWidget {
  const _StatusView({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final Future<void> Function() onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: const Color(0xFFB94BFF)),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: () => onAction(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFB94BFF)),
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryPhoto {
  const _GalleryPhoto({
    required this.title,
    required this.imageUrl,
  });

  final String title;
  final String imageUrl;

  factory _GalleryPhoto.fromJson(Map<String, dynamic> json) {
    return _GalleryPhoto(
      title: (json['title'] ?? '').toString(),
      // فقط فایل واترمارک‌شده از API برای نمایش دریافت می‌شود.
      imageUrl: (json['watermarked_file'] ?? '').toString(),
    );
  }
}
