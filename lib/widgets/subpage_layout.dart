import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_client.dart';
import '../services/banner_service.dart';
import '../utils/app_ui_standards.dart';
import 'banner_slot_widget.dart';
import 'app_tab_chips.dart';

/// مدل یک تب در صفحه‌های فرعی هاتف.
@immutable
class SubpageTab {
  const SubpageTab({
    required this.title,
    required this.child,
    this.icon,
    this.badgeCount = 0,
    this.semanticLabel,
  });

  /// عنوان قابل نمایش تب.
  final String title;

  /// محتوای تب.
  final Widget child;

  /// آیکون اختیاری تب.
  final IconData? icon;

  /// تعداد نشان تب.
  ///
  /// مقدار صفر یا منفی باعث مخفی‌شدن نشان می‌شود.
  final int badgeCount;

  /// برچسب دسترس‌پذیری تب.
  final String? semanticLabel;
}

/// قالب مشترک صفحات فرعی.
///
/// این ویجت نوار ناوبری پایین ایجاد نمی‌کند.
/// نوار ناوبری اصلی فقط توسط PersistentShell مدیریت می‌شود.
class SubpageLayout extends StatefulWidget {
  const SubpageLayout({
    super.key,
    required this.title,
    this.subtitle,
    this.body,
    this.tabs = const <SubpageTab>[],
    this.useAnnouncementsTabArtwork = false,
    this.initialTabIndex = 0,
    this.paletteOffset = 0,
    this.onTabChanged,
    this.leading,
    this.actions = const <Widget>[],
    this.showBackButton = true,
    this.onBack,
    this.backgroundColor,
    this.appBarBackgroundColor,
    this.contentPadding,
    this.safeAreaTop = false,
    this.safeAreaBottom = true,
    this.resizeToAvoidBottomInset = true,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.showBottomBanner = false,
    this.bottomBannerSlot = 'rectangle_2',
    this.bottomBannerMargin,
    this.bottomWidget,
    this.scrollableBody = false,
    this.scrollController,
    this.physics,
    this.emptyState,
    this.showAppBar = true,
    this.header,
  })  : assert(
          body != null || tabs.length > 0,
          'Either body or at least one tab must be provided.',
        ),
        assert(
          body == null || tabs.length == 0,
          'Use either body or tabs, not both.',
        ),
        assert(
          initialTabIndex >= 0,
          'initialTabIndex cannot be negative.',
        ),
        assert(
          tabs.length == 0 || initialTabIndex < tabs.length,
          'initialTabIndex is outside the tabs range.',
        ),
        assert(
          bottomBannerSlot == 'circle_1' ||
              bottomBannerSlot == 'circle_2' ||
              bottomBannerSlot == 'circle_3' ||
              bottomBannerSlot == 'rectangle_1' ||
              bottomBannerSlot == 'rectangle_2',
          'bottomBannerSlot must be one of the supported banner slots.',
        );

  /// نمایش نوار عنوان داخلی.
  ///
  /// وقتی این صفحه داخل [PersistentShell] رندر می‌شود، هدر ثابت مدرسه از
  /// پوسته می‌آید و نوار عنوان داخلی باید خاموش باشد تا هدر تکراری نسازیم.
  final bool showAppBar;

  /// ویجت اختیاری بالای نوار تب‌ها.
  ///
  /// وقتی صفحه داخل [PersistentShell] رندر می‌شود و [showAppBar] خاموش است،
  /// این slot جای نوار عنوان صفحه را می‌گیرد (عنوان + شمارنده و ...).
  final Widget? header;

  /// عنوان اصلی صفحه.
  final String title;

  /// توضیح کوتاه زیر عنوان.
  final String? subtitle;

  /// محتوای صفحهٔ بدون تب.
  final Widget? body;

  /// تب‌های صفحه.
  final List<SubpageTab> tabs;

  /// نوار تصویری پنج‌تبی مخصوص صفحهٔ اعلانات و اخبار.
  final bool useAnnouncementsTabArtwork;

  /// شمارهٔ تب اولیه.
  final int initialTabIndex;

  /// آفست پالت رنگ تب‌ها تا رنگ تب‌ها در کل برنامه تکرار نشود.
  final int paletteOffset;

  /// رویداد تغییر تب.
  final ValueChanged<int>? onTabChanged;

  /// ویجت ابتدای AppBar.
  final Widget? leading;

  /// عملیات‌های انتهای AppBar.
  final List<Widget> actions;

  /// نمایش دکمهٔ بازگشت.
  final bool showBackButton;

  /// رفتار سفارشی دکمهٔ بازگشت.
  final VoidCallback? onBack;

  /// رنگ پس‌زمینهٔ صفحه.
  final Color? backgroundColor;

  /// رنگ پس‌زمینهٔ AppBar.
  final Color? appBarBackgroundColor;

  /// فاصلهٔ داخلی محتوای صفحه.
  final EdgeInsetsGeometry? contentPadding;

  /// اعمال SafeArea در بالای صفحه.
  final bool safeAreaTop;

  /// اعمال SafeArea در پایین صفحه.
  final bool safeAreaBottom;

  /// تغییر اندازهٔ صفحه هنگام بازشدن صفحه‌کلید.
  final bool resizeToAvoidBottomInset;

  /// دکمهٔ شناور اختیاری.
  final Widget? floatingActionButton;

  /// محل دکمهٔ شناور.
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  /// نمایش بنر در انتهای صفحه.
  final bool showBottomBanner;

  /// نام slot بنر.
  ///
  /// فقط slotهای موجود در پروژه مجاز هستند:
  ///
  /// circle_1
  /// circle_2
  /// circle_3
  /// rectangle_1
  /// rectangle_2
  final String bottomBannerSlot;

  /// فاصلهٔ خارجی بنر.
  final EdgeInsetsGeometry? bottomBannerMargin;

  /// ویجت سفارشی انتهای محتوا.
  final Widget? bottomWidget;

  /// تبدیل body ساده به محتوای قابل پیمایش.
  final bool scrollableBody;

  /// کنترلر اسکرول.
  final ScrollController? scrollController;

  /// رفتار اسکرول.
  final ScrollPhysics? physics;

  /// محتوای جایگزین.
  final Widget? emptyState;

  @override
  State<SubpageLayout> createState() => _SubpageLayoutState();
}

class _SubpageLayoutState extends State<SubpageLayout> {
  late int _selectedTabIndex;

  bool get _hasTabs => widget.tabs.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _selectedTabIndex = _safeInitialIndex();
  }

  @override
  void didUpdateWidget(covariant SubpageLayout oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!_hasTabs) {
      _selectedTabIndex = 0;
      return;
    }

    final bool tabsCountChanged =
        oldWidget.tabs.length != widget.tabs.length;

    final bool initialIndexChanged =
        oldWidget.initialTabIndex != widget.initialTabIndex;

    if (tabsCountChanged || initialIndexChanged) {
      final int nextIndex = _safeInitialIndex();

      if (_selectedTabIndex >= widget.tabs.length ||
          initialIndexChanged) {
        _selectedTabIndex = nextIndex;
      }
    }
  }

  int _safeInitialIndex() {
    if (widget.tabs.isEmpty) {
      return 0;
    }

    return widget.initialTabIndex
        .clamp(0, widget.tabs.length - 1)
        .toInt();
  }

  bool _shouldReduceMotion(BuildContext context) {
    return ReducedMotionHelper.shouldReduceMotion(context);
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }

    final NavigatorState navigator = Navigator.of(context);

    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  void _selectTab(int index) {
    if (index < 0 ||
        index >= widget.tabs.length ||
        index == _selectedTabIndex) {
      return;
    }

    setState(() {
      _selectedTabIndex = index;
    });

    widget.onTabChanged?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor:
          widget.backgroundColor ?? theme.scaffoldBackgroundColor,
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
      appBar: widget.showAppBar ? _buildAppBar(context) : null,
      floatingActionButton: widget.floatingActionButton,
      floatingActionButtonLocation:
          widget.floatingActionButtonLocation,
      body: SafeArea(
        top: widget.safeAreaTop,
        bottom: widget.safeAreaBottom,
        child: Column(
          children: <Widget>[
            if (widget.header != null) widget.header!,
            if (_hasTabs) _buildTabs(context),
            Expanded(
              child: _buildMainContent(context),
            ),
            if (widget.bottomWidget != null) widget.bottomWidget!,
            if (widget.showBottomBanner)
              _SubpageBottomBanner(
                slot: widget.bottomBannerSlot,
                margin: widget.bottomBannerMargin,
              ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    final Color foregroundColor =
        theme.appBarTheme.foregroundColor ??
            theme.colorScheme.onSurface;

    final bool hasLeading =
        widget.showBackButton || widget.leading != null;

    return AppBar(
      automaticallyImplyLeading: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor:
          widget.appBarBackgroundColor ??
              theme.appBarTheme.backgroundColor ??
              theme.scaffoldBackgroundColor,
      foregroundColor: foregroundColor,
      leading: _resolveLeading(context),
      titleSpacing: hasLeading
          ? 0
          : AppUiStandards.pageHorizontalPadding,
      title: _SubpageTitle(
        title: widget.title,
        subtitle: widget.subtitle,
      ),
      actions: widget.actions,
    );
  }

  Widget? _resolveLeading(BuildContext context) {
    if (widget.leading != null) {
      return widget.leading;
    }

    if (!widget.showBackButton) {
      return null;
    }

    return IconButton(
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: _handleBack,
      icon: const Icon(Icons.arrow_forward_rounded),
    );
  }

  Widget _buildGraphicTabs(BuildContext context) {
    // Horizontal coordinates in the cropped artwork, right to left.
    const tabEdges = <double>[1428, 1124, 856, 583, 308, 0];
    const tabCenters = <double>[1261, 989, 721, 443, 165];
    final bool reduce = _shouldReduceMotion(context);

    return Material(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppUiStandards.pageHorizontalPadding,
          end: AppUiStandards.pageHorizontalPadding,
          top: AppUiStandards.space8,
          bottom: AppUiStandards.space12,
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double scale = constraints.maxWidth / 1428;
            return SizedBox(
              height: 313 * scale,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.asset(
                    'assets/images/news_tabbar.jpg',
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                  AnimatedPositioned(
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 270),
                    curve: Curves.easeOutCubic,
                    left: (tabCenters[_selectedTabIndex] - 121) * scale,
                    top: 29 * scale,
                    width: 242 * scale,
                    height: 161 * scale,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(72 * scale),
                          border: Border.all(color: const Color(0xDDFFFFFF)),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Color(0x40FFFFFF),
                              Color(0x109FF7FA),
                              Color(0x38785BFF),
                            ],
                            stops: <double>[0, 0.58, 1],
                          ),
                          boxShadow: const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x8093FDFF),
                              blurRadius: 9,
                              spreadRadius: 1,
                            ),
                            BoxShadow(
                              color: Color(0x405E44BF),
                              offset: Offset(0, 3),
                              blurRadius: 7,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  for (int index = 0; index < widget.tabs.length; index++)
                    Positioned(
                      left: tabEdges[index + 1] * scale,
                      width: (tabEdges[index] - tabEdges[index + 1]) * scale,
                      top: 0,
                      bottom: 0,
                      child: Semantics(
                        button: true,
                        selected: index == _selectedTabIndex,
                        label: widget.tabs[index].semanticLabel ??
                            widget.tabs[index].title,
                        onTap: () => _selectTab(index),
                        child: Material(
                          type: MaterialType.transparency,
                          child: InkWell(
                            excludeFromSemantics: true,
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _selectTab(index),
                          ),
                        ),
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

  Widget _buildTabs(BuildContext context) {
    if (widget.useAnnouncementsTabArtwork && widget.tabs.length == 5) {
      return _buildGraphicTabs(context);
    }
    final ThemeData theme = Theme.of(context);
    final Color backgroundColor = widget.appBarBackgroundColor ??
        theme.appBarTheme.backgroundColor ??
        theme.scaffoldBackgroundColor;

    return Material(
      color: backgroundColor,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.only(
          start: AppUiStandards.pageHorizontalPadding,
          end: AppUiStandards.pageHorizontalPadding,
          top: AppUiStandards.space8,
          bottom: AppUiStandards.space12,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: <Widget>[
                for (int index = 0; index < widget.tabs.length; index++)
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: index == widget.tabs.length - 1
                          ? 0
                          : AppUiStandards.space8,
                    ),
                    child: _buildTabPill(
                      context,
                      widget.tabs[index],
                      index == _selectedTabIndex,
                      () => _selectTab(index),
                      index: index,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabPill(
    BuildContext context,
    SubpageTab tab,
    bool selected,
    VoidCallback onPressed, {
    int index = 0,
  }) {
    final ThemeData theme = Theme.of(context);
    final AppTabPalette palette =
        AppTabPalettes.of(widget.paletteOffset + index);
    final Color accent = palette.accent;
    final Color textColor = selected ? Colors.white : palette.textStrong;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onPressed,
        child: AnimatedContainer(
          duration: ReducedMotionHelper.getSafeDuration(
            context,
            AppUiStandards.fastAnimationDuration,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: <Color>[palette.gradStart, palette.gradEnd],
                  )
                : LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: <Color>[palette.softStart, palette.softEnd],
                  ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? accent.withOpacity(0.85) : palette.border,
              width: selected ? 1.2 : 1,
            ),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: accent.withOpacity(0.32),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (tab.icon != null) ...<Widget>[
                Icon(tab.icon, size: 16, color: textColor),
                const SizedBox(width: 6),
              ],
              Text(
                tab.title,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  height: 1.2,
                  color: textColor,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              if (tab.badgeCount > 0) ...<Widget>[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withOpacity(0.28)
                        : accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tab.badgeCount.toString(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildMainContent(BuildContext context) {
    final Widget content = _hasTabs
        ? _buildTabbedContent(context)
        : _buildSingleContent();

    if (widget.contentPadding == null) {
      return content;
    }

    return Padding(
      padding: widget.contentPadding!,
      child: content,
    );
  }

  Widget _buildSingleContent() {
    final Widget content =
        widget.body ?? widget.emptyState ?? const SizedBox.shrink();

    if (!widget.scrollableBody) {
      return content;
    }

    return SingleChildScrollView(
      controller: widget.scrollController,
      physics: widget.physics ??
          const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
      child: Padding(
        padding: widget.contentPadding == null
            ? const EdgeInsets.all(
                AppUiStandards.pageHorizontalPadding,
              )
            : EdgeInsets.zero,
        child: content,
      ),
    );
  }

  Widget _buildTabbedContent(BuildContext context) {
    if (widget.tabs.isEmpty) {
      return widget.emptyState ?? const SizedBox.shrink();
    }

    final Widget selectedChild =
        widget.tabs[_selectedTabIndex].child;

    if (_shouldReduceMotion(context)) {
      return IndexedStack(
        index: _selectedTabIndex,
        children: widget.tabs
            .map((SubpageTab tab) => tab.child)
            .toList(growable: false),
      );
    }

    return AnimatedSwitcher(
      duration: ReducedMotionHelper.getSafeDuration(
        context,
        AppUiStandards.normalAnimationDuration,
      ),
      reverseDuration: ReducedMotionHelper.getSafeDuration(
        context,
        AppUiStandards.fastAnimationDuration,
      ),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (
        Widget? currentChild,
        List<Widget> previousChildren,
      ) {
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (
        Widget child,
        Animation<double> animation,
      ) {
        return FadeTransition(
          opacity: animation,
          child: child,
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(_selectedTabIndex),
        child: selectedChild,
      ),
    );
  }
}

/// عنوان AppBar صفحهٔ فرعی.
class _SubpageTitle extends StatelessWidget {
  const _SubpageTitle({
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String normalizedSubtitle = subtitle?.trim() ?? '';

    if (normalizedSubtitle.isEmpty) {
      return Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.start,
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppUiStandards.space4),
        Text(
          normalizedSubtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// دکمهٔ تب صفحهٔ فرعی.
class _SubpageTabButton extends StatelessWidget {
  const _SubpageTabButton({
    required this.tab,
    required this.selected,
    required this.reduceMotion,
    required this.onPressed,
  });

  final SubpageTab tab;
  final bool selected;
  final bool reduceMotion;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final Color backgroundColor = selected
        ? colors.primary
        : colors.surfaceVariant.withOpacity(0.72);

    final Color foregroundColor = selected
        ? colors.onPrimary
        : colors.onSurfaceVariant;

    final Widget button = InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(
        AppUiStandards.controlBorderRadius,
      ),
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : AppUiStandards.fastAnimationDuration,
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(
          minHeight: AppUiStandards.minimumTouchTarget,
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppUiStandards.space16,
          vertical: AppUiStandards.space8,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(
            AppUiStandards.controlBorderRadius,
          ),
          border: Border.all(
            color: selected
                ? colors.primary
                : colors.outlineVariant.withOpacity(0.65),
          ),
          boxShadow: selected
              ? AppUiStandards.selectionGlow(colors.primary)
              : const <BoxShadow>[],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (tab.icon != null) ...<Widget>[
              Icon(
                tab.icon,
                size: 19,
                color: foregroundColor,
              ),
              const SizedBox(width: AppUiStandards.space8),
            ],
            Text(
              tab.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                color: foregroundColor,
                fontWeight: selected
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
            if (tab.badgeCount > 0) ...<Widget>[
              const SizedBox(width: AppUiStandards.space8),
              _SubpageTabBadge(
                count: tab.badgeCount,
                selected: selected,
              ),
            ],
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: tab.semanticLabel ?? tab.title,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: button,
      ),
    );
  }
}

/// نشان تعداد روی تب.
class _SubpageTabBadge extends StatelessWidget {
  const _SubpageTabBadge({
    required this.count,
    required this.selected,
  });

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String value = count > 99 ? '99+' : count.toString();

    return Container(
      constraints: const BoxConstraints(
        minWidth: 20,
        minHeight: 20,
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: selected
            ? colors.onPrimary.withOpacity(0.22)
            : colors.error,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: selected
                  ? colors.onPrimary
                  : colors.onError,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
      ),
    );
  }
}

/// بنر اختیاری انتهای صفحه.
///
/// این ویجت از slotهای واقعی بنر استفاده می‌کند و slot جدیدی
/// مانند subpage_bottom ایجاد نمی‌کند.
class _SubpageBottomBanner extends StatelessWidget {
  const _SubpageBottomBanner({
    required this.slot,
    this.margin,
  });

  final String slot;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final ApiClient apiClient = context.read<ApiClient>();
    final BannerService bannerService = BannerService(apiClient);

    return FutureBuilder<Map<String, dynamic>>(
      future: bannerService.groupedBanners(),
      builder: (
        BuildContext context,
        AsyncSnapshot<Map<String, dynamic>> snapshot,
      ) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final Map<String, dynamic> data = snapshot.data!;

        final dynamic rawSlides = data[slot];

        final List<dynamic> slides = rawSlides is List
            ? List<dynamic>.from(rawSlides)
            : <dynamic>[];

        if (slides.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          margin: margin ??
              const EdgeInsetsDirectional.fromSTEB(
                AppUiStandards.pageHorizontalPadding,
                AppUiStandards.space8,
                AppUiStandards.pageHorizontalPadding,
                AppUiStandards.space8,
              ),
          child: BannerSlotWidget(
            slot: slot,
            slides: slides,
          ),
        );
      },
    );
  }
}
