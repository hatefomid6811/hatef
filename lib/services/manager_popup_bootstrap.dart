import 'package:flutter/widgets.dart';

import '../widgets/manager_popup_dialog.dart';
import 'manager_popup_http.dart';
import 'manager_popup_service.dart';

/// نقطه ورود واحد. بعد از لاگین (یا در initState صفحه اصلی) صدا بزنید.
class ManagerPopupBootstrap {
  static bool _running = false;

  static Future<void> maybeShow(
    BuildContext context, {
    ManagerPopupGetJson? getJson,
  }) async {
    if (_running) return;
    _running = true;
    try {
      final service = ManagerPopupService(getJson ?? managerPopupHttpGetJson);
      await ManagerPopupDialog.showIfNeeded(context, service);
    } catch (_) {
      // هرگز نباید ورود کاربر را بشکند
    } finally {
      _running = false;
    }
  }
}
