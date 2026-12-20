import 'dart:async';

import 'package:flutter/material.dart';

import '../services/manager_popup_service.dart';
import 'hatef_popup.dart';
import 'rich_message_text.dart';
import 'school_artwork_dialog.dart';

class ManagerPopupDialog extends StatelessWidget {
  const ManagerPopupDialog({
    super.key,
    required this.popup,
    required this.onDismiss,
    this.onPresented,
  });

  final ManagerPopup popup;
  final VoidCallback onDismiss;
  final VoidCallback? onPresented;

  static Future<void> showIfNeeded(
    BuildContext context,
    ManagerPopupService service, {
    required bool Function() canPresent,
  }) async {
    final popup = await service.fetch();
    if (popup == null || !await service.shouldShow(popup)) return;
    if (!context.mounted || !canPresent()) return;

    await showHatefPopup<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => ManagerPopupDialog(
        popup: popup,
        onDismiss: () => Navigator.of(dialogCtx, rootNavigator: true).pop(),
        onPresented: () => unawaited(_recordPresentation(service)),
      ),
    );
  }

  static Future<void> _recordPresentation(ManagerPopupService service) async {
    try {
      await service.markShown();
    } catch (_) {
      // Storage failure must not interrupt the displayed message.
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: SchoolArtworkDialog(
        art: SchoolPopupArt.manager,
        onClose: onDismiss,
        onPresented: onPresented,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (popup.title != 'پیام مدیریت' && popup.title != 'پیام مدیر')
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(popup.title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            if (popup.isHtml)
              Builder(
                builder: (context) => RichMessageText(
                  html: popup.content,
                  baseStyle: DefaultTextStyle.of(context).style,
                ),
              )
            else
              Text(popup.content),
          ],
        ),
      ),
    );
  }
}
