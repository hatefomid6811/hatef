import "package:flutter/material.dart";
import "package:provider/provider.dart";
import "providers/theme_provider.dart";
import "screens/splash_screen.dart";
import "services/api_client.dart";
import "services/connectivity_service.dart";
import "services/sync_engine_service.dart";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  NetworkConnectivityService().initialize();
  SyncEngineService().initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClientInstance>(create: (_) => ApiClient.instance),
        ChangeNotifierProvider(create: (_) => ThemeProvider()..restore()),
      ],
      child: const HatefApp(),
    ),
  );
}

class HatefApp extends StatelessWidget {
  const HatefApp({super.key});

  Color _seed(Map<String, dynamic> skin) {
    final raw = skin["primary"];
    if (raw is String && raw.trim().isNotEmpty) {
      final hex = raw.replaceAll("#", "").trim();
      final v = int.tryParse(hex, radix: 16);
      if (v != null) return Color(0xff000000 | v);
    }
    return const Color(0xff0f62fe);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final skin = themeProvider.skin;
    final seed = _seed(skin);
    final scheme = ColorScheme.fromSeed(seedColor: seed);
    final darkScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: "هاتف",
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        fontFamily: "Vazirmatn",
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF0F172A),
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontFamily: "Vazirmatn",
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          hintStyle: const TextStyle(
            fontFamily: "Vazirmatn",
            fontSize: 13,
            color: Color(0xFF94A3B8),
          ),
          labelStyle: const TextStyle(
            fontFamily: "Vazirmatn",
            fontSize: 13,
            color: Color(0xFF64748B),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: seed, width: 1.4),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDC2626)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.4),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: seed,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontFamily: "Vazirmatn",
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(fontFamily: "Vazirmatn", fontSize: 14),
          bodySmall: TextStyle(fontFamily: "Vazirmatn", fontSize: 12),
          titleMedium: TextStyle(
            fontFamily: "Vazirmatn",
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkScheme,
        fontFamily: "Vazirmatn",
        scaffoldBackgroundColor: const Color(0xFF0B1220),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF111C2E),
          foregroundColor: Color(0xFFE2E8F0),
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontFamily: "Vazirmatn",
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFFE2E8F0),
          ),
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(fontFamily: "Vazirmatn", fontSize: 14),
          bodySmall: TextStyle(fontFamily: "Vazirmatn", fontSize: 12),
          titleMedium: TextStyle(
            fontFamily: "Vazirmatn",
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
