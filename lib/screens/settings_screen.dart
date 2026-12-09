import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/theme_provider.dart';
import '../widgets/subpage_layout.dart';

/// تنظیمات سیستم: ظاهر برنامه، اعلان‌ها، صدا و مصرف داده.
///
/// همهٔ کلیدها در SharedPreferences ذخیره می‌شوند تا پس از بستن برنامه
/// باقی بمانند. تم از [ThemeProvider] خوانده می‌شود.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _kNotifications = 'settings_notifications_enabled';
  static const String _kSound = 'settings_sound_enabled';
  static const String _kDataSaver = 'settings_data_saver';

  bool _loading = true;
  bool _notifications = true;
  bool _sound = true;
  bool _dataSaver = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _notifications = prefs.getBool(_kNotifications) ?? true;
        _sound = prefs.getBool(_kSound) ?? true;
        _dataSaver = prefs.getBool(_kDataSaver) ?? false;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ذخیرهٔ تنظیمات ممکن نشد.')),
      );
    }
  }

  Future<void> _setMode(ThemeMode? mode) async {
    if (mode == null) return;
    await context.read<ThemeProvider>().setThemeMode(mode);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeProvider = context.watch<ThemeProvider>();

    return SubpageLayout(
      title: 'تنظیمات سیستم',
      showAppBar: false,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                _sectionTitle(theme, 'ظاهر برنامه'),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      RadioListTile<ThemeMode>(
                        value: ThemeMode.system,
                        groupValue: themeProvider.themeMode,
                        onChanged: (mode) => _setMode(mode),
                        secondary: const Icon(Icons.brightness_auto_outlined),
                        title: const Text('هماهنگ با سیستم'),
                      ),
                      RadioListTile<ThemeMode>(
                        value: ThemeMode.light,
                        groupValue: themeProvider.themeMode,
                        onChanged: (mode) => _setMode(mode),
                        secondary: const Icon(Icons.light_mode_outlined),
                        title: const Text('روشن'),
                      ),
                      RadioListTile<ThemeMode>(
                        value: ThemeMode.dark,
                        groupValue: themeProvider.themeMode,
                        onChanged: (mode) => _setMode(mode),
                        secondary: const Icon(Icons.dark_mode_outlined),
                        title: const Text('تاریک'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _sectionTitle(theme, 'اعلان‌ها و صدا'),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        value: _notifications,
                        onChanged: (value) {
                          setState(() => _notifications = value);
                          _save(_kNotifications, value);
                        },
                        secondary: const Icon(Icons.notifications_outlined),
                        title: const Text('اعلان‌های برنامه'),
                        subtitle: const Text(
                            'نمایش اعلان اعلانات جدید و خبرهای فوری'),
                      ),
                      const Divider(height: 1),
                      SwitchListTile.adaptive(
                        value: _sound,
                        onChanged: (value) {
                          setState(() => _sound = value);
                          _save(_kSound, value);
                        },
                        secondary: const Icon(Icons.volume_up_outlined),
                        title: const Text('صداهای برنامه'),
                        subtitle: const Text('پخش صدای اعلان و زنگ کلاس'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _sectionTitle(theme, 'داده و شبکه'),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        value: _dataSaver,
                        onChanged: (value) {
                          setState(() => _dataSaver = value);
                          _save(_kDataSaver, value);
                        },
                        secondary: const Icon(Icons.data_saver_on_outlined),
                        title: const Text('مصرف کم داده'),
                        subtitle: const Text(
                            'بارگذاری تصاویر با کیفیت پایین‌تر در شبکهٔ همراه'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'هاتف — نسخهٔ ۱٫۱٫۰ (build 3)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.55),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _sectionTitle(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.only(right: 4, bottom: 8),
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.primary,
          ),
        ),
      );
}
