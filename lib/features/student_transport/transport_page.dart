import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';

import '../../services/api_client.dart';
import '../../widgets/ad_placements.dart';
import '../../widgets/shell_router.dart';

part 'transport_setup.dart';

const _labels = <String, String>{
  'outbound': 'رفت', 'return': 'برگشت', 'both': 'رفت و برگشت',
  'waiting': 'در انتظار', 'boarded': 'سوار شد', 'absent': 'حاضر نبود',
  'alighted': 'پیاده شد', 'delivered': 'تحویل شد', 'failed': 'تحویل انجام نشد',
  'start': 'شروع حرکت', 'end': 'پایان سفر', 'delay': 'تأخیر', 'breakdown': 'خرابی خودرو',
  'blocked': 'انسداد مسیر', 'callback': 'درخواست تماس با مسئول سرویس',
  'pending': 'در انتظار بررسی', 'approved': 'تأیید شد', 'incomplete': 'نیاز به تکمیل',
  'rejected': 'رد شد', 'submitted': 'ثبت شد', 'review': 'در حال بررسی', 'answered': 'پاسخ داده شد',
  'driver': 'راننده', 'attendant': 'همراه', 'operator': 'مسئول سرویس', 'remove': 'لغو دسترسی',
};
String _label(Object? x) => _labels[x] ?? '${x ?? ''}';
String _date(dynamic value) {
  final date = DateTime.tryParse('$value')?.toLocal();
  return date == null ? '—' : '${date.year}/${date.month}/${date.day}  ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
}
String _path(String section) => '/api/v1/student-transport/$section/';
List<Map<String, dynamic>> _rows(dynamic value) =>
    (value as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

class TransportPage extends StatefulWidget {
  const TransportPage({super.key});
  @override
  State<TransportPage> createState() => _TransportPageState();
}

typedef _TransportAccess = ({String? token, String tenant, Map<String, dynamic> roles});

class _TransportPageState extends State<TransportPage> {
  late Future<_TransportAccess> _access;

  @override
  void initState() {
    super.initState();
    _access = _loadAccess();
    ApiClient.tenantChanges.addListener(_reset);
  }

  Future<_TransportAccess> _loadAccess() async {
    await ApiClient.init();
    final token = ApiClient.token;
    final tenant = ApiClient.tenantId;
    final response = await ApiClient.get(_path('access'));
    return (token: token, tenant: tenant, roles: Map<String, dynamic>.from(response as Map));
  }

  bool _sameAccount(_TransportAccess access) =>
      access.token == ApiClient.token && access.tenant == ApiClient.tenantId;

  void _reset() => setState(() => _access = _loadAccess());

  @override
  void dispose() {
    ApiClient.tenantChanges.removeListener(_reset);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: ShellRouter.subpageAppBar(context, 'سرویس دانش‌آموز'),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: FutureBuilder<_TransportAccess>(
          future: _access,
          builder: (context, snapshot) {
            final waiting = snapshot.connectionState != ConnectionState.done;
            final grant = snapshot.data;
            final access = waiting || grant == null || !_sameAccount(grant) ? null : grant.roles;
            final parent = access?['parent'] == true;
            final manage = access?['manage'] == true;
            final items = <(String, String, IconData, bool)>[
              ('registration', 'ثبت‌نام سرویس', Icons.assignment_outlined, parent || manage),
              ('movement', 'گزارش‌های حرکت و موقعیت زنده', Icons.route_outlined, parent || manage),
              ('reports', 'گزارش‌های والدین به مدیر', Icons.mark_chat_unread_outlined, parent || access?['principal'] == true),
              ('driver', 'گزارش‌های راننده', Icons.directions_bus, access?['crew'] == true),
            ];
            return CustomScrollView(
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  sliver: SliverToBoxAdapter(child: AdPlacementRows([['D10', 'D11', 'D12']])),
                ),
                if (waiting)
                  const SliverToBoxAdapter(child: LinearProgressIndicator()),
                if (!waiting && access == null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Card(
                        color: colors.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('ارتباط با سرویس برقرار نشد. برای باز کردن بخش‌ها دوباره تلاش کنید.',
                                style: TextStyle(color: colors.onErrorContainer)),
                              TextButton(onPressed: _reset, child: const Text('تلاش دوباره')),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (access != null && !items.any((item) => item.$4))
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Text('دسترسی سرویس برای این حساب فعال نیست.'),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 104 + MediaQuery.textScalerOf(context).scale(48),
                    ),
                    delegate: SliverChildListDelegate([
                      for (final (section, title, icon, allowed) in items)
                        Card(
                          margin: EdgeInsets.zero,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: grant == null || access == null || !allowed ? null : () {
                              if (!_sameAccount(grant)) { _reset(); return; }
                              Navigator.of(context).push(MaterialPageRoute<void>(
                                builder: (_) => _TransportSection(
                                  section: section, title: title, access: access,
                                ),
                              ));
                            },
                            child: Stack(
                              children: [
                                if (access != null && !allowed)
                                  PositionedDirectional(
                                    top: 8, end: 8,
                                    child: Icon(Icons.lock_outline, size: 16,
                                      color: colors.onSurfaceVariant,
                                      semanticLabel: 'بدون مجوز'),
                                  ),
                                Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        CircleAvatar(
                                          radius: 25,
                                          backgroundColor: allowed ? colors.primaryContainer : colors.surfaceVariant,
                                          child: Icon(icon, size: 26,
                                            color: allowed ? colors.onPrimaryContainer : colors.onSurfaceVariant),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(title, textAlign: TextAlign.center,
                                          style: theme.textTheme.titleSmall),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverToBoxAdapter(child: AdPlacementRows([['M5'], ['S9', 'S10']])),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TransportSection extends StatefulWidget {
  const _TransportSection({required this.section, required this.title, required this.access});
  final String section, title;
  final Map<String, dynamic> access;
  @override
  State<_TransportSection> createState() => _TransportSectionState();
}

class _TransportSectionState extends State<_TransportSection> {
  List<Map<String, dynamic>>? _data;
  List<Map<String, dynamic>> _queue = [];
  bool _loading = false, _saving = false, _lost = false, _invalid = false;
  String? _error, _gpsError;
  Timer? _timer, _trackingExpiry;
  Stopwatch? _trackingClock;
  StreamSubscription<Position>? _gps;
  int? _gpsTrip;
  bool _sendingPosition = false, _flushing = false;
  DateTime? _lastPosition;
  String get _section => widget.section;
  bool get _parent => widget.access['parent'] == true;
  bool get _manage => widget.access['manage'] == true;
  bool get _principal => widget.access['principal'] == true;
  final _storage = const FlutterSecureStorage();
  String get _queueKey => 'student_transport_events_${widget.access['scope'] ?? ''}';
  String? _sessionToken;
  bool get _sameSession => !_invalid && _sessionToken == ApiClient.token;

  @override
  void initState() {
    super.initState();
    _sessionToken = ApiClient.token;
    ApiClient.tenantChanges.addListener(_invalidate);
    unawaited(_initialize());
    if (_section == 'movement' || _section == 'driver') {
      _timer = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
    }
  }

  Future<void> _initialize() async {
    if (_section == 'driver') {
      try {
        final value = await _storage.read(key: _queueKey);
        if (value != null) _queue = _rows(jsonDecode(value));
      } catch (_) {
        if (mounted) setState(() => _error = 'خواندن گزارش‌های ذخیره‌شده ممکن نشد.');
      }
    }
    await _refresh();
  }

  void _invalidate() {
    setState(() { _invalid = true; _data = null; });
    _stopGps();
  }
  void _stopGps() {
    _gps?.cancel();
    _gps = null;
    _gpsTrip = null;
  }
  @override
  void dispose() {
    ApiClient.tenantChanges.removeListener(_invalidate);
    _timer?.cancel();
    _trackingExpiry?.cancel();
    _stopGps();
    super.dispose();
  }

  Future<void> _flush() async {
    if (_flushing || _queue.isEmpty || !_sameSession) return;
    _flushing = true;
    try {
      while (_queue.isNotEmpty && _sameSession) {
        await ApiClient.post(_path('event'), _queue.first);
        final remaining = _queue.skip(1).toList();
        await _storage.write(key: _queueKey, value: jsonEncode(remaining));
        _queue = remaining;
      }
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = 'ارسال بعضی گزارش‌ها انجام نشد. گزارش‌های معلق را بررسی کنید.');
    } finally {
      _flushing = false;
    }
  }

  bool _trackingFresh(Map<String, dynamic> row) {
    final ttl = row['tracking_ttl_ms'];
    final elapsed = _trackingClock?.elapsedMilliseconds;
    return !_lost && _sameSession && ttl is int && elapsed != null && ttl > elapsed;
  }

  void _scheduleTrackingExpiry() {
    _trackingExpiry?.cancel();
    final elapsed = _trackingClock?.elapsedMilliseconds;
    if (elapsed == null) return;
    int? earliest;
    for (final row in _data ?? const <Map<String, dynamic>>[]) {
      final ttl = row['tracking_ttl_ms'];
      if (ttl is int && ttl > elapsed && (earliest == null || ttl < earliest)) earliest = ttl;
    }
    if (earliest == null) return;
    _trackingExpiry = Timer(Duration(milliseconds: earliest - elapsed), () {
      if (!mounted) return;
      setState(() {});
      _scheduleTrackingExpiry();
    });
  }

  Future<void> _refresh() async {
    if (!mounted || _loading || !_sameSession) return;
    setState(() => _loading = true);
    try {
      await _flush();
      if (!_sameSession) return;
      final clock = Stopwatch()..start();
      final rows = _rows(await ApiClient.get(_path(_section)).timeout(const Duration(seconds: 12)));
      if (!mounted || !_sameSession) return;
      if (_gpsTrip != null && !rows.any((r) => r['id'] == _gpsTrip && r['can_locate'] == true)) _stopGps();
      setState(() { _data = rows; _lost = false; _trackingClock = clock; });
      _scheduleTrackingExpiry();
    } catch (error) {
      final forbidden = error is ApiException && (error.statusCode == 401 || error.statusCode == 403);
      if (forbidden) _stopGps();
      if (mounted) setState(() {
        _lost = true;
        if (forbidden) { _data = null; _invalid = true; }
        else if (_section == 'movement') {
          for (final row in _data ?? const <Map<String, dynamic>>[]) {
            final location = row['location'];
            if (location is Map) {
              location['live'] = false;
              location['lat'] = null;
              location['lon'] = null;
            }
            row['near_stop'] = null;
            row['eta_minutes'] = null;
            row['tracking_ttl_ms'] = 0;
          }
        } else if (_section != 'driver') { _data = null; }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> _post(String endpoint, Map<String, dynamic> value) async {
    if (_saving || !_sameSession) return false;
    setState(() => _saving = true);
    try {
      await ApiClient.post(_path(endpoint), value);
      await _refresh();
      return true;
    } catch (error) {
      if (error is ApiException && error.statusCode < 500) {
        _message('ثبت نشد. دسترسی، اطلاعات و وضعیت فعلی سفر را بررسی کنید.');
      } else {
        _message('ثبت تأیید نشد. اتصال اینترنت را بررسی کنید.');
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _event(int trip, String event, {int? passenger, String note = ''}) async {
    if (_saving || _flushing || !_sameSession) return;
    final payload = <String, dynamic>{'trip': trip, 'event': event, 'event_id': const Uuid().v4(),
      'occurred_at': DateTime.now().toUtc().toIso8601String(), 'note': note,
      if (passenger != null) 'passenger': passenger};
    setState(() => _saving = true);
    try {
      final items = [..._queue, payload];
      await _storage.write(key: _queueKey, value: jsonEncode(items));
      _queue = items;
      if (event == 'end') _stopGps();
      await _flush();
      await _refresh();
      if (event == 'start' && !_queue.any((e) => e['event_id'] == payload['event_id']) && mounted) {
        await _startGps(trip);
      }
    } catch (_) {
      _message('ذخیرهٔ گزارش روی گوشی انجام نشد.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _startGps(int trip) async {
    if (!_sameSession || _gpsTrip != null) return;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _message('مکان‌یاب گوشی را روشن کنید.'); return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
        _message('برای ارسال موقعیت، مجوز مکان را در تنظیمات هاتف فعال کنید.'); return;
      }
      if (!mounted || !_sameSession || _gpsTrip != null) return;
      final settings = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(accuracy: LocationAccuracy.high, intervalDuration: const Duration(seconds: 10),
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'سفر سرویس دانش‌آموز فعال است',
            notificationText: 'موقعیت خودرو در زمان سفر ارسال می‌شود.'))
        : const LocationSettings(accuracy: LocationAccuracy.high);
      setState(() { _gpsTrip = trip; _gpsError = null; _lastPosition = null; });
      _gps = Geolocator.getPositionStream(locationSettings: settings).listen((position) async {
        if (!_sameSession || _gpsTrip != trip || _sendingPosition ||
            (_lastPosition != null && DateTime.now().difference(_lastPosition!) < const Duration(seconds: 8))) return;
        _lastPosition = DateTime.now();
        _sendingPosition = true;
        try {
          await ApiClient.post(_path('location'), {'trip': trip, 'lat': position.latitude,
            'lon': position.longitude, 'captured_at': position.timestamp.toUtc().toIso8601String(),
            if (position.accuracy.isFinite && position.accuracy > 0 && position.accuracy <= 100000)
              'accuracy_m': position.accuracy});
          if (mounted && _gpsError != null) setState(() => _gpsError = null);
        } catch (_) {
          if (mounted) setState(() => _gpsError = 'آخرین موقعیت به سرور نرسید.');
        } finally {
          _sendingPosition = false;
        }
      }, onError: (Object error) {
        _stopGps();
        if (mounted) setState(() => _gpsError = 'گوشی نتوانست موقعیت را دریافت کند.');
      });
    } catch (_) {
      _stopGps();
      _message('موقعیت خودرو در این دستگاه در دسترس نیست.');
    }
  }

  Future<String?> _ask(String title, {int limit = 240, String initial = ''}) async {
    var value = initial;
    return showDialog<String>(context: context, builder: (ctx) => Directionality(textDirection: TextDirection.rtl,
      child: AlertDialog(title: Text(title), content: TextFormField(initialValue: initial, maxLength: limit,
        maxLines: 3, onChanged: (text) => value = text), actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(ctx, value.trim()), child: const Text('تأیید')),
      ]),
    ));
  }

  Future<String?> _choice(String title, List<String> options) => showDialog<String>(context: context,
    builder: (ctx) => SimpleDialog(title: Text(title), children: [for (final item in options)
      SimpleDialogOption(onPressed: () => Navigator.pop(ctx, item), child: Text(_label(item), textAlign: TextAlign.right))]));

  Future<void> _register() async {
    final direction = await _choice('مسیر سرویس', ['outbound', 'return', 'both']);
    if (direction == null || !mounted) return;
    final stop = await _ask('نشانی یا ایستگاه پیشنهادی');
    if (stop != null && stop.isNotEmpty) await _post('registration', {'direction': direction, 'stop': stop});
  }

  Future<void> _report([int? trip]) async {
    final text = await _ask('متن گزارش خصوصی برای مدیر', limit: 1200);
    if (text != null && text.isNotEmpty) await _post('reports', {'text': text, if (trip != null) 'trip': trip});
  }

  Widget _registration(Map<String, dynamic> row) => Card(child: ListTile(
    title: Text('${row['student']} · ${_label(row['direction'])}'),
    subtitle: Text('${row['stop']}\n${_label(row['status'])}${row['note'] == '' ? '' : '\n${row['note']}'}'),
    trailing: !_manage ? null : TextButton(onPressed: _saving ? null : () async {
      final status = await _choice('نتیجهٔ بررسی', ['approved', 'incomplete', 'rejected']);
      if (status == null || !mounted) return;
      final note = await _ask('توضیح برای والد (اختیاری)');
      if (note != null) await _post('review', {'id': row['id'], 'status': status, 'note': note});
    }, child: const Text('بررسی')),
  ));

  Widget _parentReport(Map<String, dynamic> row) => Card(child: ListTile(
    title: Text('${row['student']} · ${_label(row['status'])}'),
    subtitle: Text('${row['text']}\n${_date(row['created_at'])}${row['response'] == '' ? '' : '\nپاسخ: ${row['response']}'}'),
    trailing: !_principal ? null : TextButton(onPressed: _saving ? null : () async {
      final status = await _choice('وضعیت گزارش', ['review', 'answered']);
      if (status == null || !mounted) return;
      final reply = await _ask('پاسخ مدیر', limit: 1200, initial: '${row['response']}');
      if (reply != null) await _post('reply', {'id': row['id'], 'status': status, 'response': reply});
    }, child: const Text('پاسخ')),
  ));

  Future<void> _map(int trip) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('باز کردن نقشه'), content: const Text('مختصات به برنامهٔ نقشهٔ دستگاه فرستاده می‌شود.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('انصراف')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('باز کردن'))]));
    if (yes != true || !mounted || !_sameSession || _lost) return;
    // Consent can outlast the displayed sample; fetch current authorization and coordinates again.
    await _refresh();
    if (!mounted || !_sameSession || _lost || _loading) return;
    final current = (_data ?? []).where((row) => row['id'] == trip).firstOrNull;
    final location = current?['location'];
    if (current == null || !_trackingFresh(current) || location is! Map ||
        location['live'] != true || location['lat'] is! num || location['lon'] is! num) {
      _message('موقعیت تازه در دسترس نیست.'); return;
    }
    final pair = '${location['lat']},${location['lon']}';
    try {
      if (!await launchUrl(Uri.parse('geo:$pair?q=$pair'), mode: LaunchMode.externalApplication)) {
        _message('برنامهٔ نقشه روی دستگاه پیدا نشد.');
      }
    } catch (_) { _message('نقشه باز نشد.'); }
  }

  Widget _trip(Map<String, dynamic> row) {
    final id = row['id'] as int;
    final active = row['started_at'] != null && row['ended_at'] == null;
    final driver = _section == 'driver';
    final position = row['location'];
    final fresh = _trackingFresh(row);
    final live = fresh && position is Map && position['live'] == true;
    final eta = row['eta_minutes'];
    final riders = _rows(row['passengers']);
    final events = _rows(row['events']);
    final names = {for (final p in riders) p['id']: p['name']};
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${_label(row['direction'])} · پلاک ${row['plate']}${row['route'] == null ? '' : ' · ${row['route']}'}'),
        Text('زمان برنامه: ${_date(row['scheduled_at'])}'),
        Text(row['ended_at'] != null ? 'سفر تمام شد' : active ? 'در حال حرکت' : 'هنوز شروع نشده'),
        if (position is Map && !driver) ...[
          Text(live ? 'موقعیت خودرو · ${_date(position['at'])}' : 'موقعیت زنده در دسترس نیست · آخرین دریافت: ${_date(position['at'])}'),
          if (live) OutlinedButton.icon(onPressed: () => _map(id), icon: const Icon(Icons.map_outlined), label: const Text('باز کردن موقعیت فعلی در نقشه')),
        ] else if (active && !driver && _manage)
          const Text('موقعیت زنده در دسترس نیست.'),
        if (fresh && row['near_stop'] == true && !driver) const Text('سرویس به ایستگاه نزدیک شده است.'),
        if (fresh && !driver && eta is int && eta >= 1 && eta <= 5)
          Text('حدود $eta دقیقه تا ایستگاه · برآورد GPS، بدون ترافیک'),
        if (driver && row['can_start'] == true) FilledButton(onPressed: _saving ? null : () => _event(id, 'start'), child: const Text('شروع سفر')),
        if (driver && row['can_locate'] == true) OutlinedButton(
          onPressed: _gpsTrip == id ? null : () => _startGps(id),
          child: Text(_gpsTrip == id ? 'ارسال موقعیت روشن است' : 'روشن کردن ارسال موقعیت')),
        if (driver && row['can_end'] == true)
          OutlinedButton(onPressed: _saving ? null : () => _event(id, 'end'), child: const Text('پایان سفر')),
        if (driver && active && _gpsError != null) Text(_gpsError!),
        if (driver && active) TextButton(onPressed: _saving ? null : () async {
          final issue = await _choice('نوع مشکل', ['delay', 'breakdown', 'blocked', 'callback']);
          if (issue == null || !mounted) return;
          final note = await _ask('توضیح مشکل (اختیاری)', limit: 320);
          if (note != null) await _event(id, issue, note: note);
        }, child: const Text('گزارش مشکل')),
        if (!driver && _parent) TextButton(onPressed: () => _report(id), child: const Text('گزارش این سفر به مدیر')),
        for (final p in riders) ...[
          const Divider(), Text('${p['name']} · ${_label(p['status'])}'),
          Text('${p['stop']}${p['absence'] == true ? ' · غیبت اعلام شده' : ''}'),
          if (!driver && _parent && row['started_at'] == null && row['ended_at'] == null)
            TextButton(onPressed: _saving ? null : () => _post('absence', {'trip': id, 'absence': p['absence'] != true}),
              child: Text(p['absence'] == true ? 'لغو اعلام غیبت' : 'اعلام غیبت این سفر')),
          if (driver && active) Wrap(spacing: 8, children: [
            for (final next in const <String, List<String>>{
              'waiting': ['boarded', 'absent'], 'boarded': ['alighted', 'failed'],
              'alighted': ['delivered', 'failed'], 'failed': ['alighted', 'delivered'],
            }[p['status']] ?? const <String>[])
              OutlinedButton(onPressed: _saving ? null : () => _event(id, next, passenger: p['id'] as int), child: Text(_label(next))),
          ]),
        ],
        if (events.isNotEmpty) ExpansionTile(title: const Text('رخدادهای سفر'), children: [
          for (final e in events) ListTile(dense: true, title: Text('${_label(e['event'])}${names[e['passenger']] == null ? '' : ' · ${names[e['passenger']]}'}'),
            subtitle: Text('${_date(e['at'])}${e['note'] == '' ? '' : '\n${e['note']}'}')),
        ]),
      ],
    )));
  }

  Future<void> _setup() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _SetupPage(principal: _principal)));
    await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.title), actions: [
    IconButton(onPressed: _loading ? null : _refresh, icon: const Icon(Icons.refresh), tooltip: 'به‌روزرسانی'),
  ]), body: Directionality(textDirection: TextDirection.rtl, child: ListView(padding: const EdgeInsets.all(16), children: [
    if (!_sameSession) const Text('حساب یا مدرسه عوض شده است. این صفحه را دوباره باز کنید.') else ...[
      if (_loading) const LinearProgressIndicator(),
      if (_lost) const Text('اتصال به سرور برقرار نیست. برای به‌روزرسانی دوباره تلاش کنید.'),
      if (_error != null) Text(_error!),
      if (_section == 'driver') ...[
        const Text('گزارش‌ها را فقط پس از توقف خودرو ثبت کنید.'),
        if (_queue.isNotEmpty) ExpansionTile(title: Text('${_queue.length} گزارش در انتظار ارسال'), children: [
          for (final event in _queue) ListTile(title: Text(_label(event['event'])), subtitle: Text(_date(event['occurred_at'])),
            trailing: IconButton(icon: const Icon(Icons.delete_outline), tooltip: 'حذف گزارش معلق', onPressed: _saving || _flushing || _loading ? null : () async {
              final answer = await _ask('برای حذف گزارش معلق، واژه «حذف» را وارد کنید.', limit: 8);
              if (answer != 'حذف' || !mounted || _saving || _flushing || _loading || !_sameSession) return;
              setState(() => _saving = true);
              try {
                final remaining = _queue.where((e) => e['event_id'] != event['event_id']).toList();
                await _storage.write(key: _queueKey, value: jsonEncode(remaining));
                if (mounted) setState(() { _queue = remaining; _error = null; });
              } catch (_) { _message('حذف گزارش انجام نشد.'); }
              finally { if (mounted) setState(() => _saving = false); }
            })),
        ]),
      ],
      if (_section == 'registration' && _parent) FilledButton(onPressed: _saving ? null : _register, child: const Text('درخواست سرویس')),
      if ((_section == 'movement' || _section == 'registration') && _manage)
        OutlinedButton(onPressed: _setup, child: const Text('تعریف سفر و دسترسی سرویس')),
      if (_section == 'reports' && _parent) FilledButton(onPressed: _saving ? null : () => _report(), child: const Text('ثبت گزارش خصوصی')),
      if (_data?.isEmpty == true) const Padding(padding: EdgeInsets.all(12), child: Text('هنوز موردی در این بخش ثبت نشده است.')),
      for (final row in _data ?? const <Map<String, dynamic>>[])
        if (_section == 'registration') _registration(row) else if (_section == 'reports') _parentReport(row) else _trip(row),
    ],
  ])));
}
