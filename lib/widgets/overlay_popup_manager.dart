import 'package:flutter/material.dart';

import 'hatef_popup.dart';

/// مدیر پاپ‌آپ‌های سادهٔ روی صفحه (تأیید/اطلاع‌رسانی).
///
/// این کلاس گذار و ظاهر استاندارد پاپ‌آپ سادهٔ هاتف را فراهم می‌کند.
class OverlayPopupManager {
  const OverlayPopupManager._();

  /// پاپ‌آپ تأیید با دکمهٔ اصلی و اختیاری «انصراف».
  static Future<bool> showManagerAlertPopup({
    required BuildContext context,
    required String title,
    required String message,
    String confirmButtonText = 'متوجه شدم',
    String? cancelButtonText,
    Color? confirmColor,
    Future<void> Function()? onConfirm,
  }) async {
    final bool? result = await showHatefPopup<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        final ThemeData theme = Theme.of(dialogContext);
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: <Widget>[
              if (cancelButtonText != null)
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(cancelButtonText),
                ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: confirmColor ?? theme.colorScheme.primary,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(confirmButtonText),
              ),
            ],
          ),
        );
      },
    );

    if (result == true && onConfirm != null) {
      await onConfirm();
    }
    return result == true;
  }
}
