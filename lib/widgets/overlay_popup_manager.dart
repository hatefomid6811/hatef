import 'package:flutter/material.dart';

/// مدیر پاپ‌آپ‌های سراسری هاتف.
///
/// همهٔ دیالوگ‌های تأییدی/اطلاع‌رسانی که باید بالای همهٔ لایه‌ها نمایش داده شوند
/// از این کلاس عبور می‌کنند تا ظاهر یکسان، گوشه‌های گرد، فونت فارسی و رفتار
/// یکسان در حالت روشن/تیره تضمین شود.
class OverlayPopupManager {
  const OverlayPopupManager._();

  /// نمایش یک پاپ‌آپ هشدار/تأیید مدیریتی.
  ///
  /// اگر [onConfirm] داده شود، دکمهٔ تأیید نمایش داده می‌شود و پس از اجرای آن
  /// دیالوگ بسته می‌شود؛ در غیر این صورت تنها دکمهٔ «متوجه شدم» نشان داده می‌شود.
  static Future<void> showManagerAlertPopup({
    required BuildContext context,
    required String title,
    required String message,
    String confirmButtonText = 'تأیید',
    String cancelButtonText = 'انصراف',
    VoidCallback? onConfirm,
    VoidCallback? onCancel,
    bool barrierDismissible = true,
  }) async {
    if (!context.mounted) return;

    final ThemeData theme = Theme.of(context);

    await showDialog<void>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (BuildContext dialogContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            title: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              message,
              style: const TextStyle(fontSize: 14, height: 1.7),
            ),
            actions: [
              if (onConfirm != null)
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    onCancel?.call();
                  },
                  child: Text(
                    cancelButtonText,
                    style: TextStyle(color: theme.hintColor),
                  ),
                ),
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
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
