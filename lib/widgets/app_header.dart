import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../utils/app_ui_standards.dart';
import 'ticker.dart';

class SchoolHeader extends StatefulWidget implements PreferredSizeWidget {
  final String? title;
  final VoidCallback? onMenuTap;
  final VoidCallback? onSupportTap;
  final VoidCallback? onNotificationTap;
  final bool hasUnreadNotifications;

  const SchoolHeader({
    Key? key,
    this.title,
    this.onMenuTap,
    this.onSupportTap,
    this.onNotificationTap,
    this.hasUnreadNotifications = false,
  }) : super(key: key);

  static double get totalHeight => 135; // ارتفاع هدر تصویری تخته سیاه + نوار متحرک

  @override
  State<SchoolHeader> createState() => _SchoolHeaderState();

  @override
  Size get preferredSize => const Size.fromHeight(135);
}

class HeaderTickerBar extends StatefulWidget implements PreferredSizeWidget {
  const HeaderTickerBar({super.key});

  static const double _height = 54;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  State<HeaderTickerBar> createState() => _HeaderTickerBarState();
}

class _HeaderTickerBarState extends State<HeaderTickerBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _borderMotion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = ReducedMotionHelper.shouldReduceMotion(context);
    if (_reduceMotion || !TickerMode.of(context)) {
      _borderMotion.stop();
    } else if (!_borderMotion.isAnimating) {
      _borderMotion.repeat();
    }
  }

  @override
  void dispose() {
    _borderMotion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: HeaderTickerBar._height,
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: CustomPaint(
          foregroundPainter: _TickerBorderPainter(
            progress: _borderMotion,
            animated: !_reduceMotion,
          ),
          child: const Padding(
            padding: EdgeInsets.all(3),
            child: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(999)),
              child: RepaintBoundary(
                child: Ticker(
                  text: 'سامانه هوشمند هاتف - اطلاعیه‌های مهم و اخبار مدرسه',
                  height: 44,
                  backgroundColor: Color(0xFFD32F2F),
                  foregroundColor: Colors.white,
                  fontSize: 18,
                  fadeEdges: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TickerBorderPainter extends CustomPainter {
  _TickerBorderPainter({required this.progress, required this.animated})
      : super(repaint: animated ? progress : null);

  final Animation<double> progress;
  final bool animated;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;

    final rect = (Offset.zero & size).deflate(2);
    final frame = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.shortestSide / 2),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..color = const Color(0x55E26663)
        ..style = PaintingStyle.stroke,
    );
    if (!animated) return;

    final metric = (Path()..addRRect(frame)).computeMetrics().first;
    final length = metric.length;
    final head = progress.value * length;
    final tailLength = (length * 0.28).clamp(0.0, 240.0).toDouble();

    // Wrap the tail around the seam so the light never jumps or disappears.
    Path segment(double start, double end) {
      final wrappedStart = start % length;
      final wrappedEnd = wrappedStart + (end - start);
      if (wrappedEnd <= length) {
        return metric.extractPath(wrappedStart, wrappedEnd);
      }
      return metric.extractPath(wrappedStart, length)
        ..extendWithPath(metric.extractPath(0, wrappedEnd - length), Offset.zero);
    }

    canvas.drawPath(
      segment(head - tailLength * 0.72, head),
      Paint()
        ..color = const Color(0xB3FF614F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    const steps = 24;
    const tailColor = Color(0xFFFF7966);
    const headColor = Color(0xFFFFF4DF);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < steps; i++) {
      final fraction = (i + 1) / steps;
      final end = head - tailLength * (1 - fraction);
      final start = end - tailLength / steps;
      stroke.color = Color.lerp(tailColor, headColor, fraction)!
          .withOpacity(fraction * fraction);
      canvas.drawPath(segment(start, end), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _TickerBorderPainter oldDelegate) {
    return animated != oldDelegate.animated || progress != oldDelegate.progress;
  }
}

class AppHeader extends SchoolHeader {
  const AppHeader({
    Key? key,
    String? title,
    VoidCallback? onMenuTap,
    VoidCallback? onSupportTap,
    VoidCallback? onNotificationTap,
    bool hasUnreadNotifications = false,
  }) : super(
          key: key,
          title: title,
          onMenuTap: onMenuTap,
          onSupportTap: onSupportTap,
          onNotificationTap: onNotificationTap,
          hasUnreadNotifications: hasUnreadNotifications,
        );
}

class _SchoolHeaderState extends State<SchoolHeader> {
  String _schoolName = '';

  @override
  void initState() {
    super.initState();
    _loadSchoolName();
  }

  /// نام مدرسه از پوستهٔ همان مستأجر (بر اساس کد شناسه) خوانده می‌شود.
  Future<void> _loadSchoolName() async {
    final String code = ApiClient.tenantId.trim();
    if (code.isEmpty) return;
    try {
      final dynamic data = await ApiClient.schoolSkin(code);
      if (!mounted || data is! Map) return;
      final dynamic theme = data['theme'];
      final Map themeMap = theme is Map ? theme : const {};
      final String name =
          (data['name'] ?? themeMap['title'] ?? '').toString().trim();
      if (name.isNotEmpty) {
        setState(() => _schoolName = name);
      }
    } catch (_) {
      // بی‌صدا: نام پیش‌فرض نمایش داده می‌شود.
    }
  }

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.of(context).padding.top;
    final double w = MediaQuery.of(context).size.width;

    return Container(
      height: 135,
      width: double.infinity,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/header_chalkboard.jpg'),
          fit: BoxFit.fill,
          alignment: Alignment.center,
        ),
      ),
      child: Stack(
        children: [
          // دکمه منوی همبرگر (راست) روی آیکون خود عکس
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: 78,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  if (widget.onMenuTap != null) {
                    widget.onMenuTap!();
                  } else {
                    try {
                      Scaffold.of(context).openDrawer();
                    } catch (e) {}
                  }
                },
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
