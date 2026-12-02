import 'package:flutter/material.dart';

import '../services/api_client.dart';

class ContentActivityActions extends StatefulWidget {
  const ContentActivityActions({
    super.key,
    required this.contentId,
  });

  final int contentId;

  @override
  State<ContentActivityActions> createState() => _ContentActivityActionsState();
}

class _ContentActivityActionsState extends State<ContentActivityActions> {
  String? _tenant;
  String? _token;
  String? _error;
  List<_Activity> _activities = [];
  bool _loading = true;
  bool _invalid = false;
  int? _postingId;
  int _generation = 0;

  String get _path => '/api/v1/cultural-sports-contents/${widget.contentId}/activities/';

  bool get _scopeMatches => _tenant == ApiClient.instance.tenantId && _token == ApiClient.instance.token;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await ApiClient.instance.init();
    if (!mounted) return;
    _tenant = ApiClient.instance.tenantId;
    _token = ApiClient.instance.token;
    ApiClient.instance.tenantChanges.addListener(_scopeChanged);
    await _load();
  }

  @override
  void dispose() {
    _generation++;
    ApiClient.instance.tenantChanges.removeListener(_scopeChanged);
    super.dispose();
  }

  void _scopeChanged() {
    if (_scopeMatches || !mounted || _invalid) return;
    _generation++;
    setState(() {
      _invalid = true;
      _activities = [];
      _loading = false;
      _postingId = null;
      _error = null;
    });
  }

  bool _current(int generation) {
    if (!mounted || generation != _generation) return false;
    if (!_scopeMatches) {
      _scopeChanged();
      return false;
    }
    return !_invalid;
  }

  String _message(Object error) {
    if (error is ApiException) {
      switch (error.statusCode) {
        case 401: return 'نشست معتبر نیست؛ دوباره وارد شوید.';
        case 403: return 'دسترسی به این بخش ممکن نیست.';
        case 404: return 'محتوای موردنظر یافت نشد.';
        case 409: return 'انجام این عملیات در حال حاضر ممکن نیست.';
        default: return 'دریافت پاسخ سرور موفق نبود.';
      }
    }
    if (error is FormatException) return 'ساختار پاسخ سرور معتبر نیست.';
    return 'ارتباط قطع شد؛ لطفاً دوباره تلاش کنید.';
  }

  Future<void> _load() async {
    if (_invalid) return;
    if (!_scopeMatches) {
      _scopeChanged();
      return;
    }
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ApiClient.instance.get(_path);
      if (!_current(generation)) return;
      if (response is! List) throw const FormatException('Expected a list');
      final list = response.map(_Activity.fromJson).toList();
      setState(() {
        _activities = list;
      });
    } catch (error) {
      if (!_current(generation)) return;
      setState(() {
        _error = _message(error);
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _buttonLabel(_Activity activity) {
    switch (activity.applicationStatus) {
      case 'pending':
        return 'در انتظار بررسی';
      case 'approved':
        return 'تأییدشده';
      case 'rejected':
        return 'درخواست رد شده';
      default:
        switch (activity.kind) {
          case 'club':
          case 'sports_team':
            return 'ارسال درخواست عضویت';
          case 'slot':
            return 'ارسال درخواست رزرو';
          default:
            return 'ارسال درخواست ثبت‌نام';
        }
    }
  }

  Future<void> _register(_Activity activity) async {
    if (_postingId != null || _invalid) return;
    if (!_scopeMatches) {
      _scopeChanged();
      return;
    }
    final generation = _generation;
    setState(() {
      _postingId = activity.id;
      _error = null;
    });
    _Activity? updated;
    try {
      final result = await ApiClient.instance.post('$_path${activity.id}/register/', {});
      if (!_current(generation)) return;
      updated = _Activity.fromJson(result);
      if (updated.id != activity.id || !{'pending', 'approved', 'rejected'}.contains(updated.applicationStatus)) {
        throw const FormatException('Invalid application result');
      }
    } catch (error) {
      if (!_current(generation)) return;
      setState(() {
        _error = _message(error);
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _postingId = null;
        });
      }
    }
    if (!mounted || !_current(generation) || updated == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updated.applicationStatus == 'pending'
              ? 'درخواست ثبت شد و در انتظار بررسی است.'
              : updated.applicationStatus == 'approved'
                  ? 'ثبت‌نام شما قبلاً تأیید شده است.'
                  : 'این درخواست قبلاً رد شده است.',
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_invalid) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('مدرسه تغییر کرده است؛ صفحه را دوباره باز کنید.'),
      );
    }
    if (_loading && _activities.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
        for (final item in _activities)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: item.applicationStatus != 'none' ||
                            !item.enabled ||
                            _postingId != null
                        ? null
                        : () => _register(item),
                    child: _postingId == item.id
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_buttonLabel(item)),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _postingId == null ? _load : null,
          icon: const Icon(Icons.refresh),
          label: const Text('به‌روزرسانی وضعیت درخواست‌ها'),
        ),
      ],
    );
  }
}

class _Activity {
  const _Activity({
    required this.id,
    required this.title,
    required this.kind,
    required this.enabled,
    required this.registered,
    required this.applicationStatus,
  });

  final int id;
  final String title;
  final String kind;
  final bool enabled;
  final bool registered;
  final String applicationStatus;

  factory _Activity.fromJson(dynamic value) {
    if (value is! Map ||
        value['id'] is! int ||
        value['title'] is! String ||
        value['kind'] is! String ||
        value['enabled'] is! bool ||
        value['registered'] is! bool) {
      throw const FormatException('Invalid activity');
    }
    if (!{'none', 'pending', 'approved', 'rejected'}.contains(value['application_status'])) {
      throw const FormatException('Invalid application status');
    }
    return _Activity(
      id: value['id'] as int,
      title: value['title'] as String,
      kind: value['kind'] as String,
      enabled: value['enabled'] as bool,
      registered: value['registered'] as bool,
      applicationStatus: value['application_status'] as String,
    );
  }
}
