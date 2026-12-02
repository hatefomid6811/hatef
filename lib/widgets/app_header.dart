import "dart:async";
import "package:flutter/material.dart";
import "../services/api_client.dart";
import "ticker.dart";

/// Top header of the app: dynamic per-tenant school name + logo + support.
/// The school identity is loaded from the backend resolved by school id /
/// X-Tenant-ID (white-label), so each tenant sees its own name and theme.
class SchoolHeader extends StatefulWidget implements PreferredSizeWidget {
  const SchoolHeader({super.key, String title = "هاتف", VoidCallback? onSupportTap}) : title = title, onSupportTap = onSupportTap;
  final VoidCallback? onSupportTap;
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 36);
  @override
  State<SchoolHeader> createState() => _SchoolHeaderState();
}

class _SchoolHeaderState extends State<SchoolHeader> {
  Map<String, dynamic>? _tenant;
  String _ticker = "";

  static const defaultTicker = [
    '"به سامانه هاتف خوش آمدید"',    '"اعلانات مهم مدرسه را هر روز دنبال کنید"',    '"پشتیبانی تلگرام هاتف در دسترس شماست"',    '"کلاس‌های آنلاین اسکای‌روم فعال است"',  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiClient.instance.get("/api/v1/tenant/ticker/", auth: false);
      if (!mounted) return;
      setState(() {
        _tenant = data;
        final t = data["ticker_text"]?.toString() ?? "";
        // Backend keeps up to 4 admin-editable messages separated by "||";
        // fall back to the 4 built-in defaults when empty.
        _ticker = t.trim().isNotEmpty
            ? t.split("||").map((e) => e.trim()).where((e) => e.isNotEmpty).take(4).join("   •   ")
            : defaultTicker.join("   •   ");
      });
    } catch (_) {
      if (mounted) setState(() => _ticker = defaultTicker.join("   •   "));
    }
  }

  @override
  Widget build(BuildContext context) {
    final schoolName = (_tenant?["name"]?.toString() ?? "").trim();
    return AppBar(
      toolbarHeight: kToolbarHeight + 36,
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const ImageIcon(AssetImage("assets/images/photo_1792589527432.webp"), size: 28),
          const SizedBox(width: 8),
          Expanded(child: Text(schoolName.isNotEmpty ? schoolName : widget.title, overflow: TextOverflow.ellipsis)),
        ]),
        SizedBox(height: 36, child: Ticker(text: _ticker)),
      ]),
      actions: [
        IconButton(
          'tooltip: "پشتیبانی تلگرام"',          icon: const Icon(Icons.support_agent),
          onPressed: widget.onSupportTap,
        ),
      ],
    );
  }
}

/// Backwards-compatible alias used by older call sites.
typedef AppHeader = SchoolHeader;
