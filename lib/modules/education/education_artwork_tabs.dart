import 'package:flutter/material.dart';

class EducationArtworkTabs extends StatelessWidget {
  const EducationArtworkTabs({
    super.key,
    required this.controller,
    required this.attendanceOpen,
    required this.onAttendanceTap,
  });

  final TabController controller;
  final bool attendanceOpen;
  final VoidCallback onAttendanceTap;

  static const _labels = [
    'تکالیف',
    'گزارشات درسی',
    'تقویم بصری',
    'حضور و غیاب',
  ];
  // Dividers in the 986 × 220 crop, starting at the right edge.
  static const _edges = [986, 724, 495, 274, 0];
  static const _attendanceIndex = 3;
  static const _transition = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : _transition;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = constraints.maxWidth / _edges.first;
              return SizedBox(
                width: constraints.maxWidth,
                height: 220 * scale,
                child: AnimatedBuilder(
                  animation: controller,
                  child: const Image(
                    image: AssetImage('assets/images/edu_tabs_glow.png'),
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                  builder: (context, artwork) {
                    final selected = attendanceOpen
                        ? _attendanceIndex
                        : controller.index;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        artwork!,
                        AnimatedPositioned(
                          duration: duration,
                          curve: Curves.easeOutCubic,
                          left: (_edges[selected + 1] +
                                  (selected == _attendanceIndex ? 45 : 10)) *
                              scale,
                          right: (_edges.first - _edges[selected] +
                                  (selected == 0 ? 44 : 10)) *
                              scale,
                          top: 16 * scale,
                          bottom: 55 * scale,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(49 * scale),
                                border: Border.all(color: const Color(0xFFD6C5FF)),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x448F62E5),
                                    Color(0x117D5DD6),
                                    Color(0x328F62E5),
                                  ],
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x669875F5),
                                    blurRadius: 8,
                                    spreadRadius: 0.5,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Row(
                          textDirection: TextDirection.rtl,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var index = 0; index < _labels.length; index++)
                              Expanded(
                                flex: _edges[index] - _edges[index + 1],
                                child: Semantics(
                                  label: _labels[index],
                                  button: true,
                                  selected: index == selected,
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(18),
                                      onTap: index == _attendanceIndex
                                          ? onAttendanceTap
                                          : () => controller.animateTo(
                                                index,
                                                duration: duration,
                                                curve: Curves.easeOutCubic,
                                              ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
