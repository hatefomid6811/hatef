import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/services/api_client.dart';
import 'package:hatef_mobile/widgets/banner_slot_widget.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Widget _host(BannerSlotWidget banner) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(child: SizedBox(width: 180, child: banner)),
      ),
    );

Finder _slide(int page, int index) =>
    find.byKey(ValueKey(('banner-slide', page, index)));

void main() {
  const cases = [
    ('circle_1', BannerSlideEntry.fromRight, AxisDirection.right, 800, 3),
    ('circle_2', BannerSlideEntry.fromTop, AxisDirection.up, 800, 3),
    ('circle_3', BannerSlideEntry.fromLeft, AxisDirection.left, 800, 3),
    ('rectangle_1', BannerSlideEntry.fromRight, AxisDirection.right, 1100, 3),
    ('rectangle_2', BannerSlideEntry.fromLeft, AxisDirection.left, 1100, 2),
    ('rectangle_3', BannerSlideEntry.fromRight, AxisDirection.right, 1100, 3),
  ];

  for (final (slot, entry, axis, duration, count) in cases) {
    testWidgets('$slot enters from the requested edge and returns to slide 1',
        (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(_host(BannerSlotWidget(
        slot: slot,
        slides: List.generate(count, (_) => {'view_count': 7}),
        slideEntry: entry,
        slideDuration: Duration(milliseconds: duration),
      )));
      final carousel = find.byType(PageView);
      final center = tester.getCenter(carousel);
      final badge = find.byIcon(Icons.visibility);
      final badgeCenter = tester.getCenter(badge);
      expect(badgeCenter.dx, lessThan(center.dx));
      expect(badgeCenter.dy, greaterThan(center.dy));
      expect(find.text('7'), findsOneWidget);
      final controller = tester.widget<PageView>(carousel).controller!;
      final first = controller.initialPage;
      expect(_slide(first, 0), findsOneWidget);

      // Go through the wrap and the first transition of the next cycle.
      for (var step = 1; step <= count + 1; step++) {
        await tester.pump(const Duration(seconds: 5));
        await tester.pump();
        await tester.pump(Duration(milliseconds: duration ~/ 2));
        final incoming = _slide(first + step, step % count);
        final offset = tester.getCenter(incoming) - center;
        switch (axis) {
          case AxisDirection.right:
            expect(offset.dx, greaterThan(0));
          case AxisDirection.left:
            expect(offset.dx, lessThan(0));
          case AxisDirection.up:
            expect(offset.dy, lessThan(0));
          case AxisDirection.down:
            fail('No home banner enters from below');
        }
        expect(tester.getCenter(badge), badgeCenter);
        await tester.pumpAndSettle();
        expect(controller.page, closeTo(first + step, 0.001));
        expect(tester.getCenter(incoming).dx, closeTo(center.dx, 0.1));
        expect(tester.getCenter(incoming).dy, closeTo(center.dy, 0.1));
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('rectangle records a public view and reuses the returned count',
      (tester) async {
    final requests = <http.Request>[];
    ApiClient(baseUrl: 'https://example.test', tenantId: 'banner-test');
    ApiClient.setHttpClientForTesting(MockClient((request) async {
      requests.add(request);
      return http.Response('{"view_count":12}', 200);
    }));
    await tester.runAsync(ApiClient.init);
    ApiClient.token = 'must-not-be-sent';
    const banner = BannerSlotWidget(
      slot: 'rectangle_1',
      slides: [
        {'id': 300, 'view_count': 11}
      ],
    );

    await tester.pumpWidget(_host(banner));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(requests.single.method, 'POST');
    expect(requests.single.url.path, '/api/v1/banners/300/view/');
    expect(requests.single.headers['authorization'], isNull);
    expect(find.text('12'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_host(banner));
    await tester.pumpAndSettle();
    expect(requests, hasLength(1));
    expect(find.text('12'), findsOneWidget);
  });
}
