import 'package:flutter/material.dart';

import '../features/konkur/konkur_page.dart';
import '../services/api_client.dart';
import '../widgets/shell_router.dart';
import 'hamyar_plan.dart';
import 'hamyar_screen.dart';
import 'home_screen.dart';

class HamyarHubScreen extends StatelessWidget {
  const HamyarHubScreen({super.key});

  // Add another HomeSection here to open a new specialist folder.
  static final _folders = [
    HomeSection(Icons.auto_stories_outlined, 'همیار تحصیلی',
        (_) => _HamyarFolder((scope) => HamyarScreen(storageKey: scope))),
    HomeSection(Icons.event_available_outlined, 'همیار برنامه‌ریزی کنکور',
        (_) => _HamyarFolder((scope) => KonkurPage(scope: scope))),
  ];

  @override
  Widget build(BuildContext context) => HomeScreen(sections: _folders, hamyarAds: true);
}

class _HamyarFolder extends StatelessWidget {
  const _HamyarFolder(this.destination);
  final Widget Function(String?) destination;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: ApiClient.tenantChanges,
        builder: (context, tenant, _) {
          final scope = tenant.trim().isEmpty
              ? null
              : hamyarStorageKey(
                  token: ApiClient.token,
                  baseUrl: ApiClient.baseUrl,
                  tenant: tenant,
                );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => ShellRouter.pop(),
                  icon: const BackButtonIcon(),
                  label: const Text('بازگشت به پوشه‌های همیار'),
                ),
              ),
              Expanded(
                  child: KeyedSubtree(
                key: ValueKey(scope),
                child: destination(scope),
              )),
            ],
          );
        },
      );
}
