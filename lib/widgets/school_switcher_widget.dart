import "package:flutter/material.dart";
import "../services/api_client.dart";

/// Dropdown for the authenticated user's server-authorized school memberships.
class SchoolSwitcherWidget extends StatefulWidget {
  const SchoolSwitcherWidget({super.key, this.onSwitched});
  final ValueChanged<Map<String, dynamic>>? onSwitched;

  @override
  State<SchoolSwitcherWidget> createState() => _SchoolSwitcherWidgetState();
}

class _SchoolSwitcherWidgetState extends State<SchoolSwitcherWidget> {
  List<Map<String, dynamic>> _schools = const [];
  bool _loading = true;
  bool _switching = false;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final schools = await ApiClient.instance.authorizedSchools();
      final parsed = schools
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (mounted) setState(() { _schools = parsed; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = "امکان دریافت فهرست مدارس نیست"; });
    }
  }

  Future<void> _switch(Map<String, dynamic> school) async {
    final id = (school["school_id"] ?? school["id"] ?? "").toString();
    if (id.isEmpty) return;
    setState(() { _switching = true; _error = null; });
    try {
      final result = await ApiClient.instance.switchTenant(id);
      if (mounted) widget.onSwitched?.call(Map<String, dynamic>.from(result as Map));
    } catch (_) {
      if (mounted) setState(() => _error = "تغییر مدرسه انجام نشد");
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_schools.isEmpty) return Text(_error ?? "مدرسهٔ مجازی برای این حساب ثبت نشده است");
    Map<String, dynamic>? current;
    for (final s in _schools) {
      if ((s["slug"] ?? "").toString() == (ApiClient.instance.tenantId ?? "")) {
        current = s;
        break;
      }
    }
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownButtonFormField<Map<String, dynamic>>(
        value: current,
        decoration: const InputDecoration(labelText: "مدرسه"),
        items: _schools.map((school) => DropdownMenuItem(value: school, child: Text((school["name"] ?? school["slug"] ?? "مدرسه").toString()))).toList(),
        onChanged: _switching ? null : (school) { if (school != null) _switch(school); },
      ),
      if (_switching) const LinearProgressIndicator(),
      if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
    ]);
  }
}
