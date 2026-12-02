import 'package:flutter/material.dart';

/// مدیر پاپ‌آپ‌های سراسری هاتف.
///
/// یک نقطهٔ واحد برای نمایش دیالوگ‌های تأییدی/اطلاع‌رسانی با ظاهر هماهنگ،
/// تا همهٔ صفحات بدون تکرار کد از آن استفاده کنند.
class OverlayPopupManager {
  OverlayPopupManager._();

  static Future<bool?> showManagerAlertPopup({
    required BuildContext context,
    required String title,
    required String message,
    String confirmButtonText = 'متوجه شدم',
    String? cancelButtonText,
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (dialogCtx) {
        final theme = Theme.of(dialogCtx);
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.7),
            ),
            actions: [
              if (cancelButtonText != null)
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: Text(cancelButtonText),
                ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogCtx).pop(true);
                  onConfirm?.call();
                },
                child: Text(confirmButtonText),
              ),
            ],
          ),
        );
      },
    );
  }
}
