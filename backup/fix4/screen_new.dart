class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key});

  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen>
    with SingleTickerProviderStateMixin {
  static const Color _navy = Color(0xFF17325C);
  static const Color _blue = Color(0xFF2E7BD6);
  static const Color _blueSoft = Color(0xFFDCEAFB);

  late final TabController _tabController =
      TabController(length: 4, vsync: this);

  static const List<List<dynamic>> _tabs = [
    ['تکالیف', Icons.assignment_outlined],
    ['گزارشات درسی', Icons.assessment_outlined],
    ['تقویم بصری', Icons.calendar_month_outlined],
    ['حضور و غیاب', Icons.fact_check_outlined],
  ];

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: ShellRouter.subpageAppBar(context, 'آموزش و ارزیابی'),
        body: Column(
          children: [
            _pageTitle(),
            _tabStrip(),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  _AssignmentsTab(),
                  _GradesTab(),
                  _CalendarTab(),
                  _AttendanceTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageTitle() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: const Text(
        'آموزش و تکالیف',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: _navy,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          height: 1.5,
        ),
      ),
    );
  }

  Widget _tabStrip() {
    return SizedBox(
      height: 46,
      child: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            reverse: true,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _tabs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final bool active = _tabController.index == index;
              final String label = _tabs[index][0] as String;
              final IconData icon = _tabs[index][1] as IconData;
              return GestureDetector(
                onTap: () => _tabController.animateTo(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: active ? _blue : _blueSoft,
                    borderRadius: BorderRadius.circular(23),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: _blue.withOpacity(0.32),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 18,
                          color: active ? Colors.white : _navy),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          color: active ? Colors.white : _navy,
                          fontSize: 13.5,
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w600,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

