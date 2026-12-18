import 'dart:math' as math;

import 'package:flutter/material.dart';

enum CulturalDialogDesign {
  news('news', Color(0xFF591587)),
  art('art', Color(0xFFA61D17)),
  competitions('competitions', Color(0xFF126341)),
  calls('calls', Color(0xFF775011));

  const CulturalDialogDesign(this.fileName, this.ink);

  final String fileName;
  final Color ink;

  String get asset => 'assets/images/cultural_dialogs/$fileName.webp';
}

class CulturalItemDialog extends StatelessWidget {
  const CulturalItemDialog({
    super.key,
    required this.design,
    required this.title,
    required this.date,
    required this.description,
  });

  final CulturalDialogDesign design;
  final String title;
  final String date;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      alignment: Alignment.center,
      insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = math.min(
              constraints.maxHeight,
              (width * .76).clamp(238.0, 350.0).toDouble(),
            );
            // Coordinates follow the clear paper inside the supplied frame.
            const closeSize = 48.0;
            return SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    design.asset,
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                  Positioned(
                    top: math.max(height * .34, height * .29 + closeSize / 2),
                    bottom: height * .21,
                    left: width * .124,
                    right: width * .103,
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: LayoutBuilder(
                        builder: (context, viewport) => SingleChildScrollView(
                          primary: false,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: viewport.maxHeight,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      color: design.ink,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                                if (date.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      date,
                                      style: const TextStyle(
                                        color: Color(0xFF514B49),
                                        fontSize: 12,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                if (description.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      description,
                                      style: const TextStyle(
                                        color: Color(0xFF25211F),
                                        fontSize: 13,
                                        height: 1.65,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: height * .29 - closeSize / 2,
                    left: width * .868 - closeSize / 2,
                    width: closeSize,
                    height: closeSize,
                    child: IconButton(
                      tooltip: 'بستن',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, color: design.ink),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
