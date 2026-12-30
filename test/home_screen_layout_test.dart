import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/screens/home_screen.dart';
import 'package:hatef_mobile/services/api_client.dart';
import 'package:hatef_mobile/widgets/banner_slot_widget.dart';
import 'package:hatef_mobile/widgets/hatef_motion.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const _topBanner = ValueKey('rectangle_3');

void main() {
  Future<void> showHome(
    WidgetTester tester,
    String banners,
    HomeScreen screen,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = ApiClient(baseUrl: 'https://example.test', tenantId: 'home-test');
    ApiClient.setHttpClientForTesting(MockClient((request) async {
      expect(request.url.path, '/api/v1/banners/grouped/');
      return http.Response(banners, 200);
    }));
    await tester.runAsync(ApiClient.init);
    await tester.pumpWidget(Provider<ApiClient>.value(
      value: api,
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: screen),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('home banner spans three tiles and matches their height',
      (tester) async {
    await showHome(
      tester,
      '{"rectangle_3":[{"view_count":7}]}',
      const HomeScreen(),
    );

    // Measure the grid tile's outer box, not the InkWell inset by its border.
    Finder tile(String title) => find.ancestor(
          of: find.text(title),
          matching: find.byType(HomeEntrance),
        );
    final banner = tester.getRect(find.byKey(_topBanner));
    final left = tester.getRect(tile('آموزش و تکالیف'));
    final right = tester.getRect(tile('اعلانات و اخبار'));
    final circles = find.byWidgetPredicate(
      (widget) => widget is BannerSlotWidget && widget.slot == 'circle_1',
    );
    expect(banner.left, closeTo(left.left, 0.01));
    expect(banner.right, closeTo(right.right, 0.01));
    expect(banner.height, closeTo(right.height, 0.01));
    expect(banner.top, greaterThan(tester.getRect(circles).bottom));
    expect(banner.bottom, lessThan(right.top));
  });

  testWidgets('empty slot shows a placeholder and the eighth tile opens Hamyar',
      (tester) async {
    int opens = 0;
    await showHome(tester, '{"rectangle_3":[]}', HomeScreen(
      onOpenHamyar: () => opens++,
    ));
    final placeholder = find.byKey(_topBanner);
    expect(placeholder, findsOneWidget);
    expect(find.descendant(of: placeholder, matching: find.text('جایگاه تبلیغات')),
        findsOneWidget);
    final hamyar = find.text('همیار');
    expect(tester.getTopLeft(hamyar).dx,
        lessThan(tester.getTopLeft(find.text('سرویس دانش‌آموز')).dx));
    await tester.tap(hamyar);
    await tester.pumpAndSettle();
    expect(opens, 1);
  });

  testWidgets('custom folders do not include the extra home banner or tile',
      (tester) async {
    await showHome(
      tester,
      '{"rectangle_3":[{"view_count":7}]}',
      HomeScreen(sections: [
        HomeSection(Icons.folder, 'پوشه', (_) => const SizedBox.shrink()),
      ]),
    );
    expect(find.text('پوشه'), findsOneWidget);
    expect(find.byKey(_topBanner), findsNothing);
    expect(find.text('همیار'), findsNothing);
  });
}
