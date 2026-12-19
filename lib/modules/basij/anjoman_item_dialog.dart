import 'dart:math' as math;

import 'package:flutter/material.dart';

enum AnjomanItemFrame {
  news('news.webp'),
  calls('calls.webp');

  const AnjomanItemFrame(this.filename);

  final String filename;
}

class AnjomanItemDialog extends StatelessWidget {
  const AnjomanItemDialog({
    super.key,
    required this.frame,
    required this.title,
    required this.description,
  });

  final AnjomanItemFrame frame;
  final String title;
  final String description;

  // Measurements in pixels of the two cropped frames.
  static const _artSize = Size(939, 836);
  static const _contentRect = Rect.fromLTRB(80, 232, 859, 700);
  static const _closeCenter = Offset(874, 122);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = math.min(
            math.min(560.0, constraints.maxWidth) / _artSize.width,
            constraints.maxHeight / _artSize.height,
          );
          final size = _artSize * scale;
          final closeSize = math.min(
            math.min(size.width, size.height),
            math.max(48.0, 76 * scale),
          );
          final closeLeft = (_closeCenter.dx * scale - closeSize / 2)
              .clamp(0.0, size.width - closeSize)
              .toDouble();
          final closeTop = (_closeCenter.dy * scale - closeSize / 2)
              .clamp(0.0, size.height - closeSize)
              .toDouble();

          return Center(
            widthFactor: 1,
            heightFactor: 1,
            child: SizedBox.fromSize(
              size: size,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/anjoman_dialogs/${frame.filename}',
                      fit: BoxFit.fill,
                      excludeFromSemantics: true,
                    ),
                  ),
                  Positioned.fromRect(
                    rect: Rect.fromLTRB(
                      _contentRect.left * scale,
                      _contentRect.top * scale,
                      _contentRect.right * scale,
                      _contentRect.bottom * scale,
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
                                style: const TextStyle(
                                  color: Color(0xFF182438),
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              description,
                              style: const TextStyle(
                                color: Color(0xFF253149),
                                fontSize: 14,
                                height: 1.7,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: closeLeft,
                    top: closeTop,
                    width: closeSize,
                    height: closeSize,
                    child: IconButton(
                      tooltip: 'بستن پنجره',
                      // The visible cross is already drawn on the frame.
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
