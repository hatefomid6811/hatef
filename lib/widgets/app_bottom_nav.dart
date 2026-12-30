import 'package:flutter/material.dart';

import 'hatef_motion.dart';

/// The artwork and touch areas share the same bounds. Indices are right to
/// left and match the existing shell, including Hamyar at the dashboard index.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadUrgentCount = 0,
  });

  static const int itemCount = 5;
  static const int urgentNewsIndex = 1;
  static const int hamyarIndex = 3;

  static const double _aspectRatio = 1692 / 290;
  // Widths between the separators in the cropped artwork, right to left.
  static const List<int> _touchWidths = [395, 293, 304, 304, 396];
  static const List<String> _labels = [
    'خانه',
    'خبر فوری',
    'هاتف',
    'همیار',
    'پروفایل',
  ];

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadUrgentCount;

  @override
  Widget build(BuildContext context) {
    final selectedIndex =
        currentIndex >= 0 && currentIndex < itemCount ? currentIndex : 0;

    return Semantics(
      container: true,
      label: 'نوار ناوبری پایین',
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 84 * _aspectRatio),
          child: AspectRatio(
            aspectRatio: _aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/hatef_red_bottom_nav.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                  errorBuilder: (_, __, ___) => const ColoredBox(
                    color: Color(0xFF72261D),
                  ),
                ),
                Row(
                  textDirection: TextDirection.rtl,
                  children: List.generate(itemCount, (i) {
                    return Expanded(
                      flex: _touchWidths[i],
                      child: Semantics(
                        button: true,
                        selected: i == selectedIndex,
                        label: _labels[i],
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onTap(i),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (i == urgentNewsIndex &&
                                  unreadUrgentCount > 0) ...[
                                const Positioned.fill(
                                  child: IgnorePointer(
                                    child: FractionallySizedBox(
                                      widthFactor: 0.94,
                                      heightFactor: 0.86,
                                      child: UrgentIconFlash(),
                                    ),
                                  ),
                                ),
                                Positioned(
                                    top: 6, right: 8, child: _badge(context)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = unreadUrgentCount;
    final text = count > 99 ? '99+' : '$count';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      constraints: const BoxConstraints(minWidth: 18),
      decoration: BoxDecoration(
        color: scheme.error,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.surface, width: 1.5),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          color: scheme.onError,
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
