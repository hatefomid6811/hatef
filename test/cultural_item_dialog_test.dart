import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/modules/cultural/cultural_item_dialog.dart';
import 'package:hatef_mobile/modules/cultural/cultural_screen.dart';
import 'package:hatef_mobile/widgets/shell_router.dart';

void main() {
  testWidgets('each cultural card opens its own centered dialog', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 780);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const ShellScope(child: CulturalScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    const tabs = {
      'اخبار و رویدادها': CulturalDialogDesign.news,
      'گروه‌های هنری': CulturalDialogDesign.art,
      'مسابقات': CulturalDialogDesign.competitions,
      'فراخوان‌ها': CulturalDialogDesign.calls,
    };
    for (final tab in tabs.entries) {
      await tester.tap(find.bySemanticsLabel(tab.key));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مشاهده'));
      await tester.pumpAndSettle();
      final dialog = find.byType(CulturalItemDialog);
      expect(tester.widget<CulturalItemDialog>(dialog).design, tab.value);
      final artwork = find.descendant(
        of: dialog,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == tab.value.asset,
        ),
      );
      expect(artwork, findsOneWidget);
      expect(tester.getCenter(artwork), const Offset(195, 390));
      await tester.tap(find.byTooltip('بستن'));
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
    }
  });
}
