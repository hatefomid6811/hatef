import 'package:flutter/material.dart';

/// The Basij artwork and its right-to-left touch zones share a TabController
/// with the page view, so the glow also responds to a horizontal swipe.
class BasijArtworkTabs extends StatelessWidget {
  const BasijArtworkTabs({super.key, required this.controller});

  final TabController controller;

  static const _labels = ['رویداد و خبرها', 'گزارش تصویری', 'فراخوان‌ها'];
  static const _edges = <double>[997, 651, 341, 0];
  static const _artHeight = 249.0;

  List<double> _strengths(double position, bool reduceMotion) {
    final current = controller.index;
    final previous = controller.previousIndex;
    return List<double>.generate(_labels.length, (index) {
      if (reduceMotion) return index == current ? 1.0 : 0.0;
      if (controller.indexIsChanging && current != previous) {
        // Tapping a non-adjacent tab should not flash the intermediate tab.
        final progress = ((position - previous) / (current - previous))
            .clamp(0.0, 1.0)
            .toDouble();
        if (index == current) return progress;
        if (index == previous) return 1 - progress;
        return 0;
      }
      return (1 - (position - index).abs()).clamp(0.0, 1.0).toDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final animation = controller.animation!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = constraints.maxWidth / _edges.first;
              return SizedBox(
                width: constraints.maxWidth,
                height: _artHeight * scale,
                child: AnimatedBuilder(
                  animation: Listenable.merge([controller, animation]),
                  child: const Image(
                    image: AssetImage('assets/images/basij_tabbar.png'),
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                  builder: (context, artwork) => Stack(
                    fit: StackFit.expand,
                    children: [
                      artwork!,
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _BasijTabGlow(
                            _strengths(animation.value, reduceMotion),
                          ),
                        ),
                      ),
                      for (var index = 0; index < _labels.length; index++)
                        Positioned(
                          left: _edges[index + 1] * scale,
                          width: (_edges[index] - _edges[index + 1]) * scale,
                          top: 0,
                          bottom: 0,
                          child: Semantics(
                            label: _labels[index],
                            button: true,
                            selected: controller.index == index,
                            inMutuallyExclusiveGroup: true,
                            child: Material(
                              type: MaterialType.transparency,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => controller.animateTo(
                                  index,
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BasijTabGlow extends CustomPainter {
  const _BasijTabGlow(this.strengths);

  final List<double> strengths;

  // Insets from the sloped top and beveled lower edge, in image coordinates.
  static const _outlines = <List<Offset>>[
    [Offset(658, 50), Offset(959, 15), Offset(981, 211), Offset(658, 211)],
    [Offset(348, 87), Offset(644, 52), Offset(644, 211), Offset(348, 211)],
    [Offset(61, 120), Offset(334, 89), Offset(334, 211), Offset(19, 211)],
  ];
  static const _tints = [Color(0xFFA4FFF8), Color(0xFF8DDCFF), Color(0xFFD5AEFF)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / BasijArtworkTabs._edges.first,
      size.height / BasijArtworkTabs._artHeight,
    );
    for (var index = 0; index < _outlines.length; index++) {
      final strength = strengths[index];
      if (strength == 0) continue;
      final path = Path()..addPolygon(_outlines[index], true);
      final tint = _tints[index];
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tint.withAlpha((84 * strength).round()),
              tint.withAlpha((18 * strength).round()),
              tint.withAlpha((54 * strength).round()),
            ],
            stops: const [0, 0.62, 1],
          ).createShader(path.getBounds()),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 10
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
          ..color = tint.withAlpha((225 * strength).round()),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 4
          ..color = Colors.white.withAlpha((230 * strength).round()),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BasijTabGlow oldDelegate) =>
      strengths[0] != oldDelegate.strengths[0] ||
      strengths[1] != oldDelegate.strengths[1] ||
      strengths[2] != oldDelegate.strengths[2];
}
