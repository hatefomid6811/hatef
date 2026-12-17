import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TileIconSet {
  final String id;
  final String name;
  final String base;
  const TileIconSet(this.id, this.name, this.base);
}

/// بانک ۱۲ گروه آیکون کاشی‌ها. گروه ۱ پیش‌فرض است و از فایل‌های موجود استفاده می‌کند.
class TileSkinStore {
  static const String prefsKey = 'tile_icon_set';
  static const String defaultSetId = 'set01';

  static const List<String> modules = <String>[
    'announcements', 'messages', 'education', 'media', 'online', 'cultural',
    'gallery', 'magazine', 'podcast', 'newspaper', 'parvareshi', 'sports', 'anjoman',
  ];

  static const List<TileIconSet> sets = <TileIconSet>[
    TileIconSet('set01', 'گروه ۱ — سه‌بعدی آبی/نارنجی (پیش‌فرض)', 'assets/images/tiles'),
    TileIconSet('set02', 'گروه ۲', 'assets/images/tiles/set02'),
    TileIconSet('set03', 'گروه ۳', 'assets/images/tiles/set03'),
    TileIconSet('set04', 'گروه ۴', 'assets/images/tiles/set04'),
    TileIconSet('set05', 'گروه ۵', 'assets/images/tiles/set05'),
    TileIconSet('set06', 'گروه ۶', 'assets/images/tiles/set06'),
    TileIconSet('set07', 'گروه ۷', 'assets/images/tiles/set07'),
    TileIconSet('set08', 'گروه ۸', 'assets/images/tiles/set08'),
    TileIconSet('set09', 'گروه ۹', 'assets/images/tiles/set09'),
    TileIconSet('set10', 'گروه ۱۰', 'assets/images/tiles/set10'),
    TileIconSet('set11', 'گروه ۱۱', 'assets/images/tiles/set11'),
    TileIconSet('set12', 'گروه ۱۲', 'assets/images/tiles/set12'),
  ];

  static final ValueNotifier<String> current = ValueNotifier<String>(defaultSetId);
  static bool _loaded = false;

  static TileIconSet byId(String id) =>
      sets.firstWhere((TileIconSet s) => s.id == id, orElse: () => sets.first);

  static String asset(String module, {String? setId}) {
    final String id = setId ?? current.value;
    return '${byId(id).base}/$module.png';
  }

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? saved = prefs.getString(prefsKey);
      if (saved != null && sets.any((TileIconSet s) => s.id == saved)) {
        current.value = saved;
      }
    } catch (_) {}
  }

  static Future<void> select(String id) async {
    current.value = byId(id).id;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, current.value);
    } catch (_) {}
  }
}
