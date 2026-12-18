import 'dart:math' as math;

import 'package:flutter/material.dart';

const _frames = <String, String>{
  'educational': 'school_news',
  'administrative': 'general_notice',
  'financial': 'special_notice',
  'extracurricular': 'educational_events',
};

String? announcementFrameForTab(String tag) {
  final frame = _frames[tag];
  return frame == null
      ? null
      : 'assets/images/announcement_dialogs/$frame.webp';
}

class AnnouncementChalkboardDialog extends StatelessWidget {
  const AnnouncementChalkboardDialog({
    super.key,
    required this.frame,
    required this.categoryTitle,
    required this.title,
    required this.message,
  });

  final String frame;
  final String categoryTitle;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // All coordinates refer to the same crop of the four supplied frames.
          const frameWidth = 874.0;
          const frameHeight = 763.0;
          final width = math.min(
            540.0,
            math.min(
              constraints.maxWidth,
              constraints.maxHeight * frameWidth / frameHeight,
            ),
          );
          final scale = width / frameWidth;
          final buttonSize = math.max(48.0, 92 * scale);
          return Center(
            widthFactor: 1,
            heightFactor: 1,
            child: SizedBox(
              width: width,
              height: frameHeight * scale,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      frame,
                      fit: BoxFit.fill,
                      excludeFromSemantics: true,
                    ),
                  ),
                  Positioned(
                    left: 32 * scale,
                    right: 36 * scale,
                    top: 229 * scale,
                    bottom: 32 * scale,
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
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF20392F),
                                ),
                              ),
                            ),
                            if (message.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                message,
                                style: textTheme.bodyMedium?.copyWith(
                                  height: 1.6,
                                  color: const Color(0xFF302D25),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: math.max(0.0, 52 * scale - buttonSize / 2),
                    top: math.max(0.0, 52 * scale - buttonSize / 2),
                    width: buttonSize,
                    height: buttonSize,
                    child: IconButton(
                      tooltip: 'بستن پنجرهٔ $categoryTitle',
                      // The visible × is already part of the supplied artwork.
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
