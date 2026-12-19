import 'dart:math' as math;

import 'package:flutter/material.dart';

enum EducationBookFrame { assignments, grades }

/// A floating detail view with a separate scroll area on each page.
class EducationBookDialog extends StatelessWidget {
  const EducationBookDialog({
    super.key,
    required this.frame,
    required this.rightPage,
    required this.leftPage,
  });

  final EducationBookFrame frame;
  final Widget rightPage;
  final Widget leftPage;

  static const _artRatio = 1694 / 792;
  static const _ink = Color(0xFF382D23);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(
            760.0,
            math.min(constraints.maxWidth, constraints.maxHeight * _artRatio),
          );
          final height = width / _artRatio;
          final target = math.min(48.0, height);
          final closeLeft = (width * .934 - target / 2)
              .clamp(0.0, math.max(0.0, width - target))
              .toDouble();
          final closeTop = (height * .135 - target / 2)
              .clamp(0.0, height - target)
              .toDouble();
          final rightTop = math.min(height * .6, closeTop + target + 2);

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
                      'assets/images/education_detail_dialogs/${frame.name}.webp',
                      fit: BoxFit.fill,
                      excludeFromSemantics: true,
                    ),
                  ),
                  Positioned(
                    left: width * .535,
                    right: width * .10,
                    top: rightTop,
                    bottom: height * .23,
                    child: _page(context, rightPage),
                  ),
                  Positioned(
                    left: width * .11,
                    right: width * .522,
                    top: height * .12,
                    bottom: height * .18,
                    child: _page(context, leftPage),
                  ),
                  Positioned(
                    left: closeLeft,
                    top: closeTop,
                    width: target,
                    height: target,
                    child: IconButton(
                      tooltip: 'بستن پنجره',
                      // The cross is part of the book image.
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

  Widget _page(BuildContext context, Widget child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF17325C),
          onSurface: _ink,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: _ink, fontSize: 13, height: 1.5),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(primary: false, child: child),
        ),
      ),
    );
  }
}
