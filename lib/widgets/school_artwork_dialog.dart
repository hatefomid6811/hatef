import 'dart:math' as math;

import 'package:flutter/material.dart';

enum SchoolPopupArt { urgent, manager }

/// Positions real, scrollable text and controls over the supplied artwork.
class SchoolArtworkDialog extends StatefulWidget {
  const SchoolArtworkDialog({
    super.key,
    required this.art,
    required this.content,
    required this.onClose,
    this.onPresented,
  });

  final SchoolPopupArt art;
  final Widget content;
  final VoidCallback onClose;
  final VoidCallback? onPresented;

  @override
  State<SchoolArtworkDialog> createState() => _SchoolArtworkDialogState();
}

class _SchoolArtworkDialogState extends State<SchoolArtworkDialog> {
  Animation<double>? _animation;
  bool _reported = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (_animation != animation) {
      _animation?.removeStatusListener(_onAnimationStatus);
      _animation = animation;
      _animation?.addStatusListener(_onAnimationStatus);
    }
    if (animation?.status == AnimationStatus.completed) {
      _onAnimationStatus(AnimationStatus.completed);
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _reported) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _reported ||
          _animation?.status != AnimationStatus.completed ||
          ModalRoute.of(context)?.isCurrent != true) return;
      _reported = true;
      widget.onPresented?.call();
    });
  }

  @override
  void dispose() {
    _animation?.removeStatusListener(_onAnimationStatus);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final urgent = widget.art == SchoolPopupArt.urgent;
    final nativeWidth = urgent ? 1024.0 : 955.0;
    final nativeHeight = urgent ? 783.0 : 778.0;
    final content = urgent
        ? const Rect.fromLTRB(416, 274, 952, 618)
        : const Rect.fromLTRB(111, 178, 899, 714);
    final close = urgent ? const Offset(955, 205) : const Offset(866, 90);
    final label = urgent ? 'خبر فوری' : 'پیام مدیر';
    return Dialog(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: LayoutBuilder(builder: (context, constraints) {
        final width = math.min(
            540.0,
            math.min(constraints.maxWidth,
                constraints.maxHeight * nativeWidth / nativeHeight));
        final scale = width / nativeWidth;
        final height = nativeHeight * scale;
        return Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Semantics(
            scopesRoute: true,
            explicitChildNodes: true,
            namesRoute: true,
            label: label,
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    urgent
                        ? 'assets/images/urgent_news_popup.webp'
                        : 'assets/images/manager_message_popup.webp',
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                  Positioned.fromRect(
                    rect: Rect.fromLTRB(
                        content.left * scale,
                        content.top * scale,
                        content.right * scale,
                        content.bottom * scale),
                    child: Directionality(
                      textDirection: TextDirection.rtl,
                      child: SingleChildScrollView(
                        primary: false,
                        child: DefaultTextStyle(
                          style:
                              Theme.of(context).textTheme.bodyMedium!.copyWith(
                                    color: const Color(0xFF202B30),
                                    fontSize: 15,
                                    height: 1.65,
                                  ),
                          child: widget.content,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: (close.dx * scale - 24)
                        .clamp(0.0, math.max(0.0, width - 48))
                        .toDouble(),
                    top: (close.dy * scale - 24)
                        .clamp(0.0, math.max(0.0, height - 48))
                        .toDouble(),
                    width: 48,
                    height: 48,
                    child: Semantics(
                      label: 'بستن $label',
                      button: true,
                      child: InkWell(
                        key: const ValueKey('school-popup-close'),
                        borderRadius: BorderRadius.circular(24),
                        onTap: widget.onClose,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
