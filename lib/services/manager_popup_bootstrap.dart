import 'package:flutter/widgets.dart';

import '../widgets/manager_popup_dialog.dart';
import 'api_client.dart';
import 'manager_popup_service.dart';

/// Called once on the first home screen of the signed-in shell.
class ManagerPopupBootstrap {
  static Future<void> maybeShow(
    BuildContext context, {
    required bool Function() canPresent,
  }) async {
    try {
      await ApiClient.init();
      if (!context.mounted || !canPresent()) return;
      final tenant = ApiClient.tenantId;
      final base = ApiClient.baseUrl;
      final token = ApiClient.token;
      final service = ManagerPopupService((path) async {
        final data = await ApiClient.get(path);
        return data is Map ? Map<String, dynamic>.from(data) : {};
      }, scope: '$base/$tenant', cacheEnabled: false);
      await ManagerPopupDialog.showIfNeeded(context, service,
          canPresent: () =>
              ApiClient.tenantId == tenant &&
              ApiClient.baseUrl == base &&
              ApiClient.token == token &&
              canPresent());
    } catch (_) {
      // A message or network failure must never block entry to the app.
    }
  }
}
