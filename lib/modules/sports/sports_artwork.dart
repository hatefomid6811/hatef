import 'dart:math' as math;

import 'package:flutter/material.dart';

const _assetRoot = 'assets/images/sports_artwork';

class SportsArtworkTabs extends StatelessWidget {
  const SportsArtworkTabs({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _labels = ['رویدادها و اخبار', 'مسابقات ورزشی', 'تناسب اندام'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 1482 / 275,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                '$_assetRoot/tab_bar.webp',
                excludeFromSemantics: true,
              ),
              Row(
                textDirection: TextDirection.rtl,
                children: List.generate(_labels.length, (index) {
                  return Expanded(
                    child: Semantics(
                      label: _labels[index],
                      button: true,
                      selected: selectedIndex == index,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: () => onSelected(index),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 8,
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment((1 - selectedIndex) * 1.0, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / 3,
              child: Center(
                child: Container(
                  height: 4,
                  width: 58,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9DD900),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: const Color(0xFF456000)),
                    boxShadow: const [
                      BoxShadow(color: Color(0x669DD900), blurRadius: 5),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// Dimensions and positions are measured within the cropped artwork.
enum SportsDetailFrame {
  news(
    'news_frame.webp',
    Size(901, 929),
    Rect.fromLTRB(52, 312, 847, 844),
    Offset(835, 207),
  ),
  match(
    'match_frame.webp',
    Size(979, 967),
    Rect.fromLTRB(94, 371, 879, 822),
    Offset(905, 305),
  );

  const SportsDetailFrame(
    this.filename,
    this.size,
    this.textBounds,
    this.closeCenter,
  );

  final String filename;
  final Size size;
  final Rect textBounds;
  final Offset closeCenter;
}

class SportsDetailDialog extends StatelessWidget {
  const SportsDetailDialog({
    super.key,
    required this.frame,
    required this.title,
    required this.date,
    required this.description,
  });

  final SportsDetailFrame frame;
  final String title;
  final String date;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = math.min(
            560 / frame.size.width,
            math.min(
              constraints.maxWidth / frame.size.width,
              constraints.maxHeight / frame.size.height,
            ),
          );
          final width = frame.size.width * scale;
          final height = frame.size.height * scale;
          final closeSize = math.min(width, math.max(48.0, 110 * scale));
          final textBounds = frame.textBounds;
          return Center(
            widthFactor: 1,
            heightFactor: 1,
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      '$_assetRoot/${frame.filename}',
                      fit: BoxFit.fill,
                      excludeFromSemantics: true,
                    ),
                  ),
                  Positioned.fromRect(
                    rect: Rect.fromLTRB(
                      textBounds.left * scale,
                      textBounds.top * scale,
                      textBounds.right * scale,
                      textBounds.bottom * scale,
                    ),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: SingleChildScrollView(
                        primary: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: textTheme.titleMedium?.copyWith(
                                  color: const Color(0xFF132B54),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (date.trim().isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                date,
                                style: textTheme.bodySmall?.copyWith(
                                  color: const Color(0xFF344F71),
                                ),
                              ),
                            ],
                            if (description.trim().isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                description,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: const Color(0xFF192A40),
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: math.min(
                      width - closeSize,
                      math.max(
                        0.0,
                        frame.closeCenter.dx * scale - closeSize / 2,
                      ),
                    ),
                    top: math.max(
                      0.0,
                      frame.closeCenter.dy * scale - closeSize / 2,
                    ),
                    width: closeSize,
                    height: closeSize,
                    child: IconButton(
                      tooltip: 'بستن پنجره',
                      // The visible close icon is already drawn on the frame.
                      icon: const SizedBox.shrink(),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
