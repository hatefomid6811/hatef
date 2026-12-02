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
        Provider<ApiClient>(
          create: (_) => ApiClient.instance,
        ),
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
    return MaterialApp(
      title: "هاتف",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: skin != null && skin["primary"] is String
              ? Color(int.parse(
                  skin["primary"].toString().replaceAll("#", "0xff"),
                ))
              : const Color(0xff0f62fe),
        ),
        fontFamily: "Vazirmatn",
      ),
      home: const SplashScreen(),
    );
  }
}
