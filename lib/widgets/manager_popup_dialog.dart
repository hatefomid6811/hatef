import 'package:flutter/material.dart';

import '../services/manager_popup_service.dart';
import 'hatef_popup.dart';
import 'rich_message_text.dart';

const _neonGreen = Color(0xFF00FF66);
const _neonBlue = Color(0xFF2EA8FF);
const _bg = Color(0xFF0B0B0B);

/// پاپ‌آپ «پیام مدیریت» — بستن اجباری: فقط با دکمه «متوجه شدم».
class ManagerPopupDialog extends StatelessWidget {
  final ManagerPopup popup;
  final VoidCallback onDismiss;

  const ManagerPopupDialog({
    super.key,
    required this.popup,
    required this.onDismiss,
  });

  static Future<void> showIfNeeded(
    BuildContext context,
    ManagerPopupService service,
  ) async {
    final popup = await service.fetch();
    if (popup == null) return;
    if (!await service.shouldShow(popup)) return;
    if (!context.mounted) return;

    await showHatefPopup<void>(
      context: context,
      barrierDismissible: false, // بستن با لمس بیرون: ممنوع
      builder: (dialogCtx) => ManagerPopupDialog(
        popup: popup,
        onDismiss: () => Navigator.of(dialogCtx, rootNavigator: true).pop(),
      ),
    );
    // فقط پس از تأیید کاربر «دیده‌شده» ثبت می‌شود
    await service.markShown(popup);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final maxH = mq.size.height * 0.82;
    // بزرگ‌نمایی متن را خودِ Flutter اعمال می‌کند؛ دستی اعمال نکنید (دوبار بزرگ می‌شود).

    return PopScope(
      canPop: false, // دکمه back اندروید هم پاپ‌آپ را نمی‌بندد
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // عنوان — بالای کادر، آبی نئونی (مطابق تصویر)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    popup.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _neonBlue,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      shadows: [
                        Shadow(color: _neonBlue, blurRadius: 14),
                        Shadow(color: _neonBlue, blurRadius: 28),
                      ],
                    ),
                  ),
                ),
                // کادر سبز نئونی
                Flexible(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _neonGreen, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: const Color.fromRGBO(0, 255, 102, 0.55),
                          blurRadius: 26,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: popup.isHtml
                          ? RichMessageText(
                              html: popup.content,
                              baseStyle: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                height: 1.8,
                              ),
                            )
                          : SelectableText(
                              popup.content,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                height: 1.8,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _neonGreen,
                      foregroundColor: Colors.black,
                      minimumSize: const Size.fromHeight(50),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: onDismiss,
                    child: Text(
                      'متوجه شدم',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
