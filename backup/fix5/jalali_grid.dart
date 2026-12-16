class _JalaliGrid extends StatelessWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final List<dynamic> Function(DateTime day) eventsForDay;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<DateTime> onMonthChanged;
  const _JalaliGrid({
    required this.focusedDay,
    required this.selectedDay,
    required this.eventsForDay,
    required this.onDaySelected,
    required this.onMonthChanged,
  });

  static DateTime _firstDayOf(int jy, int jm) {
    final start = DateTime(jy + 621, 3, 19);
    for (var i = 0; i < 380; i++) {
      final d = start.add(Duration(days: i));
      final j = _JalaliDate.fromDateTime(d);
      if (j.year == jy && j.month == jm && j.day == 1) return d;
    }
    return start;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final jalali = _JalaliDate.fromDateTime(focusedDay);
    final first = _firstDayOf(jalali.year, jalali.month);
    final nextFirst = jalali.month == 12
        ? _firstDayOf(jalali.year + 1, 1)
        : _firstDayOf(jalali.year, jalali.month + 1);
    final daysInMonth = nextFirst.difference(first).inDays;
    final offset = (first.weekday - 6) % 7; // شنبه = ستون اول
    final rows = ((offset + daysInMonth) + 6) ~/ 7;
    final now = DateTime.now();
    const weekdayLabels = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
    return Column(children: [
      Row(children: [
        IconButton(
          icon: const Icon(Icons.chevron_right),
          onPressed: () => onMonthChanged(first.subtract(const Duration(days: 1))),
        ),
        Expanded(
          child: Text(
            '${_JalaliDate._monthNames[jalali.month - 1]} ${faDigits(jalali.year)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onMonthChanged(nextFirst),
        ),
      ]),
      Row(children: weekdayLabels.map((l) => Expanded(child: Text(l, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.blueGrey.shade600)))).toList()),
      const SizedBox(height: 6),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(child: _cell(r * 7 + c, offset, daysInMonth, first, now)),
        ]),
    ]);
  }

  Widget _cell(int i, int offset, int daysInMonth, DateTime first, DateTime now) {
    final dayNum = i - offset + 1;
    if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox(height: 42);
    final date = first.add(Duration(days: dayNum - 1));
    final selected = selectedDay != null && _sameDay(date, selectedDay!);
    final isToday = _sameDay(date, now);
    final events = eventsForDay(date);
    return InkWell(
      borderRadius: BorderRadius.circular(21),
      onTap: () => onDaySelected(date),
      child: Container(
        height: 42,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? Colors.indigo : (isToday ? Colors.indigo.withOpacity(0.3) : Colors.transparent),
        ),
        child: Stack(alignment: Alignment.center, children: [
          Text(faDigits(dayNum), style: TextStyle(fontWeight: FontWeight.bold, color: selected ? Colors.white : Colors.black)),
          if (events.isNotEmpty)
            Positioned(
              bottom: 5,
              child: Row(mainAxisSize: MainAxisSize.min, children: events.take(3).map((e) {
                final type = e is Map ? e['event_type'] : null;
                return Container(margin: const EdgeInsets.symmetric(horizontal: 1), width: 5, height: 5, decoration: BoxDecoration(shape: BoxShape.circle, color: _eventColor(type?.toString())));
              }).toList()),
            ),
        ]),
      ),
    );
  }

  Color _eventColor(String? t) {
    switch (t?.toLowerCase()) {
      case 'exam': return Colors.red;
      case 'assignment': return Colors.orange;
      case 'online_class': return Colors.blue;
      case 'cultural': return Colors.purple;
      case 'holiday': return Colors.green;
      default: return Colors.indigo;
    }
  }
}

