import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/screens/marketer_screen.dart';

void main() {
  testWidgets('first visit blocks panels in a scrollable mandatory dialog', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: MarketerScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('تکمیل پرونده همکاری'), findsOneWidget);
    expect(find.text('شناسنامه اداری'), findsNothing);
    expect(find.text('کد پرسنلی'), findsNothing);
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);

    final submit = find.text('تأیید');
    await tester.scrollUntilVisible(submit, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('شناسنامه اداری'), findsNothing);
  });
}
