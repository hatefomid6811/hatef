import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'ticker.dart';

class SchoolHeader extends StatefulWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onSupportTap;

  const SchoolHeader({
    super.key,
    this.title = 'هاتف',
    this.onSupportTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 42);

  @override
  State<SchoolHeader> createState() => _SchoolHeaderState();
}

class _SchoolHeaderState extends State<SchoolHeader> {
  String _ticker = 'به سامانه یکپارچه هاتف خوش آمدید';

  @override
  void initState() {
    super.initState();
    _fetchTicker();
  }

  Future<void> _fetchTicker() async {
    try {
      final res = await http.get(Uri.parse('https://hatef.ir/api/v1/tenant/ticker/'));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map && data['ticker'] != null && (data['ticker'] as String).isNotEmpty) {
          if (mounted) {
            setState(() {
              _ticker = data['ticker'];
            });
          }
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      centerTitle: true,
      elevation: 2,
      backgroundColor: theme.colorScheme.primary,
      foregroundColor: theme.colorScheme.onPrimary,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'منوی برنامه',
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Text(
        widget.title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      ),
      actions: [
        if (widget.onSupportTap != null)
          IconButton(
            icon: const Icon(Icons.headset_mic_outlined),
            tooltip: 'پشتیبانی',
            onPressed: widget.onSupportTap,
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(42),
        child: Container(
          width: double.infinity,
          color: theme.colorScheme.surfaceVariant.withOpacity(0.95),
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Ticker(text: _ticker),
        ),
      ),
    );
  }
}

typedef AppHeader = SchoolHeader;
