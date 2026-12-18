import 'dart:math' as math;

import 'package:flutter/material.dart';

// Coordinates are measured in each cropped frame, not in the original image.
enum BasijItemArtwork {
  news(
    'news.webp',
    Size(881, 944),
    Rect.fromLTRB(61, 199, 818, 809),
    Offset(802, 126),
    Offset(440, 872),
  ),
  calls(
    'calls.webp',
    Size(855, 891),
    Rect.fromLTRB(60, 190, 795, 762),
    Offset(790, 120),
    Offset(428, 823),
  );

  const BasijItemArtwork(
    this.filename,
    this.size,
    this.content,
    this.closeCenter,
    this.footerCenter,
  );

  final String filename;
  final Size size;
  final Rect content;
  final Offset closeCenter;
  final Offset footerCenter;
}

class BasijItemDialog extends StatelessWidget {
  const BasijItemDialog({
    super.key,
    required this.artwork,
    required this.title,
    required this.description,
  });

  final BasijItemArtwork artwork;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).pop();

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = math.min(
            math.min(560.0, constraints.maxWidth) / artwork.size.width,
            constraints.maxHeight / artwork.size.height,
          );
          final frameSize = artwork.size * scale;
          final area = artwork.content;
          final closeSide = math.min(
            frameSize.width,
            math.max(44.0, 100 * scale),
          );
          final footerWidth = 310 * scale;
          final footerHeight = math.min(
            frameSize.height,
            math.max(44.0, 68 * scale),
          );

          Rect controlBounds(Offset center, double width, double height) {
            return Rect.fromLTWH(
              (center.dx * scale - width / 2)
                  .clamp(0.0, frameSize.width - width)
                  .toDouble(),
              (center.dy * scale - height / 2)
                  .clamp(0.0, frameSize.height - height)
                  .toDouble(),
              width,
              height,
            );
          }

          return Center(
            widthFactor: 1,
            heightFactor: 1,
            child: SizedBox.fromSize(
              size: frameSize,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/basij_dialogs/${artwork.filename}',
                      excludeFromSemantics: true,
                      fit: BoxFit.fill,
                    ),
                  ),
                  Positioned.fromRect(
                    rect: Rect.fromLTRB(
                      area.left * scale,
                      area.top * scale,
                      area.right * scale,
                      area.bottom * scale,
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
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF102849),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              description,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.7,
                                color: Color(0xFF18283C),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fromRect(
                    rect: controlBounds(
                      artwork.closeCenter,
                      closeSide,
                      closeSide,
                    ),
                    child: IconButton(
                      tooltip: 'بستن پنجره',
                      // The cross is part of the artwork.
                      icon: const SizedBox.shrink(),
                      onPressed: close,
                    ),
                  ),
                  Positioned.fromRect(
                    rect: controlBounds(
                      artwork.footerCenter,
                      footerWidth,
                      footerHeight,
                    ),
                    child: TextButton(
                      onPressed: close,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFFF4D7),
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: SizedBox(
                        height: 56 * scale,
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'بستن',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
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
    );
  }
}
