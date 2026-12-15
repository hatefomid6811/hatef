import "package:flutter/material.dart";
import "package:provider/provider.dart";
import "providers/theme_provider.dart";
import "screens/splash_screen.dart";
import "services/api_client.dart";
import "services/connectivity_service.dart";
import "services/sync_engine_service.dart";
import "theme/app_theme.dart";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  NetworkConnectivityService().initialize();
  SyncEngineService().initialize();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>(create: (_) => ApiClient()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const HatefApp(),
    ),
  );
}

class HatefApp extends StatelessWidget {
  const HatefApp({super.key});

  @override
  Widget build(BuildContext context) {
    final skin = context.watch<ThemeProvider>().skin;
    Color? seed;
    final raw = skin?["primary"];
    if (raw is String && raw.trim().isNotEmpty) {
      final hex = raw.replaceAll("#", "").trim();
      final value = int.tryParse(hex, radix: 16);
      if (value != null) seed = Color(0xFF000000 | value);
    }
    return MaterialApp(
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      title: "هاتف",
      debugShowCheckedModeBanner: false,
      theme: buildHatefTheme(seed: seed),
      home: const SplashScreen(),
    );
  }
}
