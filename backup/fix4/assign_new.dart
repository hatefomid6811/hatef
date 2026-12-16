class _AssignmentsTabState extends State<_AssignmentsTab> {
  static const Color _navy = Color(0xFF17325C);

  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  static const List<Map<String, dynamic>> _placeholderItems = [
    {
      'title': 'تکلیف ریاضی هفتهٔ جاری',
      'course': 'ریاضی',
      'due_at': '۱۴۰۴ آبان ۱۰',
      'icon': Icons.menu_book_rounded,
      'accent': 0xFF2E7BD6,
      'soft': 0xFFDCEAFB,
      'isPlaceholder': true,
    },
    {
      'title': 'گزارش پیشرفت تحصیلی',
      'course': 'گزارش',
      'due_at': '۱۴۰۴ آبان ۸',
      'icon': Icons.workspace_premium_rounded,
      'accent': 0xFF9B51C9,
      'soft': 0xFFEEDFF8,
      'isPlaceholder': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ApiClient.get('/api/v1/education/assignments/');
      if (mounted) {
        setState(() {
          _items = _results(response);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _items = [];
          _error = 'خطا در بارگذاری تکالیف: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final bool usingPlaceholders = _items.isEmpty;
    final List<Map<String, dynamic>> rows = usingPlaceholders
        ? _placeholderItems
        : _items
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
        children: [
          if (_error != null) _errorBanner(),
          if (usingPlaceholders) _placeholderHint(),
          ...rows.map(_assignmentCard),
        ],
      ),
    );
  }

  Widget _errorBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE9A0A0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded,
              color: Color(0xFFC0392B), size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'دریافت تکالیف از سرور انجام نشد؛ موارد زیر نمونه هستند.',
              style: TextStyle(
                color: Color(0xFFC0392B),
                fontSize: 12,
                height: 1.7,
              ),
            ),
          ),
          TextButton(
            onPressed: _load,
            child: const Text('تلاش مجدد', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _placeholderHint() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 4),
      child: Text(
        'نمونهٔ پیش‌فرض — با ثبت اولین تکلیف توسط مدیر، به‌صورت خودکار حذف می‌شود.',
        style: TextStyle(
          color: _navy.withOpacity(0.6),
          fontSize: 11.5,
          height: 1.7,
        ),
      ),
    );
  }

  Widget _assignmentCard(Map<String, dynamic> item) {
    final bool isPlaceholder = item['isPlaceholder'] == true;
    final Color accent = Color(item['accent'] as int? ?? 0xFF2E7BD6);
    final Color soft = Color(item['soft'] as int? ?? 0xFFDCEAFB);
    final IconData icon =
        item['icon'] as IconData? ?? Icons.assignment_outlined;
    final String title = item['title']?.toString() ?? 'بدون عنوان';
    final String course = item['course']?.toString() ?? 'نامشخص';
    final String due = item['due_at']?.toString() ?? 'تعیین نشده';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withOpacity(0.35)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            if (isPlaceholder) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content:
                      Text('این مورد نمونه است و پس از ثبت محتوا جایگزین می‌شود.'),
                ),
              );
              return;
            }
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) =>
                  _AssignmentDetailSheet(item: item, onSubmitted: _load),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: accent.withOpacity(0.3)),
                  ),
                  child: Icon(icon, color: accent, size: 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'درس: $course',
                        style: TextStyle(
                          color: _navy.withOpacity(0.7),
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.calendar_today_rounded,
                              size: 13, color: accent),
                          const SizedBox(width: 5),
                          Text(
                            due,
                            style: TextStyle(
                              color: accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          if (!isPlaceholder)
                            Icon(Icons.arrow_back_ios_new,
                                size: 13, color: accent),
                        ],
                      ),
                    ],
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

