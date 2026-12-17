import 'package:flutter/material.dart';
import '../services/tile_skin_store.dart';

/// آیکون کاشی: تصویر گروه انتخاب‌شده؛ اگر تصویر نبود، آیکون متریال.
class TileIcon extends StatefulWidget {
  final String moduleKey;
  final IconData fallbackIcon;
  final double size;
  final Color? color;

  const TileIcon({
    super.key,
    required this.moduleKey,
    required this.fallbackIcon,
    this.size = 36,
    this.color,
  });

  @override
  State<TileIcon> createState() => _TileIconState();
}

class _TileIconState extends State<TileIcon> {
  @override
  void initState() {
    super.initState();
    TileSkinStore.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: TileSkinStore.current,
      builder: (BuildContext context, String setId, Widget? _) {
        return Image.asset(
          TileSkinStore.asset(widget.moduleKey, setId: setId),
          width: widget.size,
          height: widget.size,
          fit: BoxFit.contain,
          errorBuilder: (BuildContext c, Object e, StackTrace? s) =>
              Icon(widget.fallbackIcon, size: widget.size, color: widget.color),
        );
      },
    );
  }
}
