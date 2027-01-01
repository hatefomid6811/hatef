import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/screens/splash_screen.dart';

void main() {
  testWidgets('Hatef artwork shows both Persian labels and the source assets',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: HatefSplashArtwork(animation: kAlwaysCompleteAnimation),
    ));

    expect(find.text('هاتف'), findsOneWidget);
    expect(find.text('سامانه هوشمند مدیریت مدارس'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    final images = tester.widgetList<Image>(find.byType(Image));
    expect(images.map((image) => (image.image as AssetImage).assetName),
        containsAll([
      'assets/images/splash_chickpea.webp',
      'assets/images/splash_hatef_original.webp',
    ]));
    expect(tester.takeException(), isNull);
  });

  testWidgets('small splash remains scrollable and respects reduced motion',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 390);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 390),
          textScaler: TextScaler.linear(2),
          disableAnimations: true,
        ),
        child: const HatefSplashArtwork(animation: kAlwaysDismissedAnimation),
      ),
    ));

    expect(find.byType(Scrollable), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(ShaderMask), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
