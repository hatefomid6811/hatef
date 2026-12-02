import "package:flutter/material.dart";

/// Subscription call-to-action placed at the lower-right lawn area of login.
class SubscriptionButtonWidget extends StatelessWidget {
  const SubscriptionButtonWidget({super.key, this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Align(
          alignment: Alignment.centerRight,
          child: Semantics(
            button: true,
            'label: "ثبت اشتراک"',            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xffffa726), Color(0xffef6c00)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Color(0x44000000), blurRadius: 12, offset: Offset(0, 5)),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onPressed,
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.card_membership_rounded, color: Colors.white, size: 22),
                        SizedBox(width: 9),
                        Text(
                          '"ثبت اشتراک"',                          style: TextStyle(
                            fontFamily: "Vazirmatn",
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
