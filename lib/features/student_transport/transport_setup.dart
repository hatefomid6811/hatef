part of 'transport_page.dart';

class _SetupPage extends StatefulWidget {
  const _SetupPage({required this.principal});
  final bool principal;

  @override
  State<_SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends State<_SetupPage> {
  final _route = TextEditingController(), _plate = TextEditingController();
  final _stops = <int, Map<String, dynamic>>{};
  List<Map<String, dynamic>> _crew = [], _accounts = [], _registrations = [];
  String _direction = 'outbound', _kind = 'driver';
  String? _driver, _attendant, _account, _status;
  DateTime? _scheduled;
  bool _loading = true, _saving = false, _invalid = false;
  late final String? _token = ApiClient.token;
  bool get _valid => mounted && !_invalid && ApiClient.token == _token;

  @override
  void initState() {
    super.initState();
    ApiClient.tenantChanges.addListener(_invalidate);
    unawaited(_load());
  }

  void _invalidate() => setState(() {
    _invalid = true;
    _crew = []; _accounts = []; _registrations = []; _stops.clear();
  });

  @override
  void dispose() {
    ApiClient.tenantChanges.removeListener(_invalidate);
    _route.dispose();
    _plate.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_valid) return;
    setState(() { _loading = true; _status = null; });
    try {
      final data = await Future.wait([ApiClient.get(_path('setup')), ApiClient.get(_path('registration'))]);
      if (!_valid) return;
      setState(() {
        _crew = _rows(data[0]['crew']);
        _accounts = _rows(data[0]['accounts']);
        _registrations = _rows(data[1]).where((r) => r['status'] == 'approved').toList();
        if (!_crew.any((e) => e['id'] == _driver && e['kind'] == 'driver')) _driver = null;
        if (!_crew.any((e) => e['id'] == _attendant && e['kind'] == 'attendant')) _attendant = null;
        if (!_accounts.any((e) => e['id'] == _account)) _account = null;
        _stops.removeWhere((id, _) => !_registrations.any((r) => r['id'] == id));
      });
    } catch (_) {
      if (_valid) setState(() => _status = 'اطلاعات سرویس دریافت نشد.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save(String section, Map<String, dynamic> body, String success) async {
    if (!_valid || _saving) return;
    setState(() { _saving = true; _status = null; });
    try {
      await ApiClient.post(_path(section), body);
      if (!_valid) return;
      if (section == 'access') await _load();
      if (!_valid) return;
      setState(() {
        _status = success;
        if (section == 'setup') { _scheduled = null; _stops.clear(); }
      });
    } catch (_) {
      if (_valid) setState(() => _status = 'ثبت تأیید نشد؛ اطلاعات، دسترسی و اتصال را بررسی کنید.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _schedule() async {
    final today = DateTime.now();
    final day = await showDatePicker(context: context, initialDate: today, firstDate: today,
      lastDate: today.add(const Duration(days: 365)));
    if (day == null || !_valid) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time == null || !_valid) return;
    setState(() => _scheduled = DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  Future<void> _point(int id) async {
    final current = _stops[id];
    if (current == null) return;
    var latitude = '${current['lat'] ?? ''}', longitude = '${current['lon'] ?? ''}';
    final coordinate = await showDialog<Map<String, double>>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('مختصات اختیاری ایستگاه'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(initialValue: latitude, onChanged: (v) => latitude = v,
          decoration: const InputDecoration(labelText: 'عرض جغرافیایی'),
          keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true)),
        TextFormField(initialValue: longitude, onChanged: (v) => longitude = v,
          decoration: const InputDecoration(labelText: 'طول جغرافیایی'),
          keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, <String, double>{}), child: const Text('حذف مختصات')),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
        TextButton(onPressed: () {
          final lat = double.tryParse(latitude), lon = double.tryParse(longitude);
          if (lat != null && lon != null && lat.isFinite && lon.isFinite && lat.abs() <= 90 && lon.abs() <= 180) {
            Navigator.pop(ctx, {'lat': lat, 'lon': lon});
          }
        }, child: const Text('ثبت')),
      ],
    ));
    if (coordinate != null && _valid && _stops.containsKey(id)) {
      setState(() => _stops[id] = {'registration': id, ...coordinate});
    }
  }

  Widget _select(String title, String? value, List<Map<String, dynamic>> choices, ValueChanged<String?> change) =>
    DropdownButtonFormField<String>(value: value, isExpanded: true,
      decoration: InputDecoration(labelText: title),
      items: [for (final c in choices) DropdownMenuItem(value: '${c['id']}',
        child: Text('${c['name']}${c['phone'] == null ? '' : ' · ${c['phone']}'}', overflow: TextOverflow.ellipsis))],
      onChanged: _saving ? null : change);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تعریف سفر سرویس'), actions: [
      IconButton(icon: const Icon(Icons.refresh), onPressed: _loading || _saving || !_valid ? null : _load),
    ]),
    body: Directionality(textDirection: TextDirection.rtl, child: ListView(padding: const EdgeInsets.all(16), children: [
      if (!_valid) const Text('حساب یا مدرسه عوض شده است.') else ...[
        if (_loading || _saving) const LinearProgressIndicator(),
        if (_status != null) Text(_status!),
        if (widget.principal) ...[
          _select('حساب کارکنان', _account, _accounts, (value) => setState(() => _account = value)),
          _select('نقش سرویس', _kind, [for (final id in ['driver', 'attendant', 'operator', 'remove']) {'id': id, 'name': _label(id)}],
            (value) => setState(() => _kind = value!)),
          OutlinedButton(onPressed: _account == null || _saving || _loading ? null : () => _save('access', {'user': _account, 'kind': _kind}, 'دسترسی به‌روزرسانی شد.'),
            child: const Text('ثبت دسترسی')),
          const Divider(),
        ],
        _select('مسیر', _direction, [for (final id in ['outbound', 'return']) {'id': id, 'name': _label(id)}],
          (value) => setState(() { _direction = value!; _stops.clear(); })),
        TextField(controller: _route, maxLength: 120, decoration: const InputDecoration(labelText: 'نام مسیر')),
        TextField(controller: _plate, maxLength: 24, decoration: const InputDecoration(labelText: 'پلاک خودرو')),
        _select('راننده', _driver, _crew.where((e) => e['kind'] == 'driver').toList(), (value) => setState(() => _driver = value)),
        _select('همراه (اختیاری)', _attendant ?? '', [{'id': '', 'name': 'بدون همراه'}, ..._crew.where((e) => e['kind'] == 'attendant')],
          (value) => setState(() => _attendant = value == '' ? null : value)),
        OutlinedButton(onPressed: _saving ? null : _schedule, child: Text(_scheduled == null ? 'روز و ساعت حرکت' : _date(_scheduled!.toIso8601String()))),
        const Text('دانش‌آموزان را به ترتیب ایستگاه انتخاب کنید.'),
        for (final r in _registrations.where((item) => item['direction'] == _direction)) ListTile(
          title: Text('${r['student']} · ${r['stop']}'),
          leading: Checkbox(value: _stops.containsKey(r['id']), onChanged: _saving ? null : (enabled) => setState(() {
            final id = r['id'] as int;
            if (enabled == true) { _stops[id] = {'registration': id}; } else { _stops.remove(id); }
          })),
          trailing: !_stops.containsKey(r['id']) ? null : TextButton(onPressed: _saving ? null : () => _point(r['id'] as int),
            child: Text('ایستگاه ${_stops.keys.toList().indexOf(r['id'] as int) + 1}')),
        ),
        FilledButton(onPressed: _loading || _saving || _driver == null || _scheduled == null || _stops.isEmpty ? null : () {
          if (_route.text.trim().isEmpty || _plate.text.trim().isEmpty) {
            setState(() => _status = 'نام مسیر و پلاک را وارد کنید.'); return;
          }
          if (_scheduled!.isBefore(DateTime.now())) {
            setState(() => _status = 'زمان حرکت باید در آینده باشد.'); return;
          }
          _save('setup', {'direction': _direction, 'route': _route.text.trim(), 'plate': _plate.text.trim(),
            'driver': _driver, if (_attendant != null) 'attendant': _attendant,
            'scheduled_at': _scheduled!.toUtc().toIso8601String(), 'passengers': _stops.values.toList()}, 'سفر تعریف شد.');
        }, child: const Text('ثبت سفر')),
      ],
    ])),
  );
}
