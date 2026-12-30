import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/screens/subscription_registration_screen.dart';
import 'package:hatef_mobile/services/subscription_flow_api.dart';

class _StubApi extends SubscriptionFlowApi {
  final calls = <String>[];
  String? renewalIdentifier;
  String? receipt;
  var paymentStatus = 'pending';

  @override
  Future<String?> pendingReceipt() async => receipt;

  @override
  Future<void> clearReceipt() async => receipt = null;

  @override
  Future<Map<String, dynamic>> call(
    String action, [
    Map<String, dynamic>? body,
  ]) async {
    calls.add(action);
    if (action == 'renewal-challenge') {
      renewalIdentifier = body?['identifier'] as String?;
    }
    return switch (action) {
      'renewal-challenge' => {'challenge': 'test-challenge'},
      'renewal-verify' => {
        'verified': true,
        'renewal_token': 'test-token',
        'profile': {
          'school_name': 'مدرسه نمونه',
          'status_label': 'منقضی شده',
          'icon_id': 'book',
        },
      },
      'payment-status' => {
        'status': paymentStatus,
        'kind': 'renewal',
        'sms_sent': true,
      },
      _ => throw StateError('Unexpected call: $action'),
    };
  }
}

Future<void> _open(WidgetTester tester, _StubApi api) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => SubscriptionRegistrationScreen(api: api),
            ),
            child: const Text('باز کردن'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('باز کردن'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) =>
    _tapWidget(tester, find.text(label));

Future<void> _tapWidget(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder, warnIfMissed: true);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'normalizes Persian and Arabic numbers and validates Iranian mobiles',
    () {
      expect(subscriptionMobile('+۹۸ ۹۱۲-۳۴۵۶۷۸۹'), '09123456789');
      expect(subscriptionMobile('٠٩١٢٣٤٥٦٧٨٩'), '09123456789');
      expect(subscriptionMobile('08123456789'), isNull);
      expect(isSubscriptionNationalId('۰۱۲۳۴۵۶۷۸۹'), isTrue);
      expect(isSubscriptionNationalId('12345x7890'), isFalse);
    },
  );

  testWidgets('registration opens the personal form without submitting it', (
    tester,
  ) async {
    final api = _StubApi();
    await _open(tester, api);
    await _tap(tester, 'ثبت‌نام جدید (بار اول)');
    expect(find.text('مشخصات فردی'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(5));
    await _tap(tester, 'ادامه');
    expect(find.text('تعرفه اشتراک'), findsNothing);
    expect(api.calls, isEmpty);
  });

  testWidgets('province and city search is RTL and scoped to the province', (
    tester,
  ) async {
    await _open(tester, _StubApi());
    await _tap(tester, 'ثبت‌نام جدید (بار اول)');
    final province = find.byKey(const ValueKey('subscription-province-picker'));
    final city = find.byKey(const ValueKey('subscription-city-picker'));
    final search = find.byKey(const ValueKey('subscription-location-search'));
    Finder option(String label) => find.widgetWithText(ListTile, label);
    Finder cityValue(String label) =>
        find.descendant(of: city, matching: find.text(label));

    expect(cityValue('ابتدا استان را انتخاب کنید.'), findsOneWidget);

    await _tapWidget(tester, province);
    final searchField = tester.widget<TextField>(search);
    expect(searchField.textDirection, TextDirection.rtl);
    expect(Directionality.of(tester.element(search)), TextDirection.rtl);
    await tester.enterText(search, 'آذربايجان شرقي');
    await tester.pumpAndSettle();
    await _tapWidget(tester, option('آذربایجان شرقی'));

    await _tapWidget(tester, city);
    await tester.enterText(search, 'ارومیه');
    await tester.pumpAndSettle();
    expect(find.text('گزینه‌ای پیدا نشد.'), findsOneWidget);
    await tester.enterText(search, 'تبريز');
    await tester.pumpAndSettle();
    await _tapWidget(tester, option('تبریز'));
    expect(cityValue('تبریز'), findsOneWidget);

    await _tapWidget(tester, province);
    await tester.enterText(search, 'اصفهان');
    await tester.pumpAndSettle();
    await _tapWidget(tester, option('اصفهان'));
    expect(cityValue('تبریز'), findsNothing);

    await _tapWidget(tester, city);
    await tester.enterText(search, 'نجف آباد');
    await tester.pumpAndSettle();
    await _tapWidget(tester, option('نجف‌آباد'));
    expect(cityValue('نجف‌آباد'), findsOneWidget);
  });

  testWidgets(
    'renewal profile is read-only and appears only after verification',
    (tester) async {
      final api = _StubApi();
      await _open(tester, api);
      await _tap(tester, 'تمدید اشتراک کاربران قبلی');
      await tester.enterText(find.byType(TextFormField), '۰۹۱۲۳۴۵۶۷۸۹');
      await _tap(tester, 'دریافت کد تأیید');
      expect(api.renewalIdentifier, '09123456789');
      expect(find.text('مدرسه نمونه'), findsNothing);
      await tester.enterText(find.byType(TextFormField), '۱۲۳۴۵۶');
      await _tap(tester, 'تأیید و نمایش اشتراک');
      expect(find.text('مدرسه نمونه'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(api.calls, ['renewal-challenge', 'renewal-verify']);
    },
  );

  testWidgets('renewal accepts an 8-digit school code but not a national ID', (
    tester,
  ) async {
    final api = _StubApi();
    await _open(tester, api);
    await _tap(tester, 'تمدید اشتراک کاربران قبلی');
    final identifier = find.byType(TextFormField);
    await tester.enterText(identifier, '۰۱۲۳۴۵۶۷۸۹');
    await _tap(tester, 'دریافت کد تأیید');
    expect(api.calls, isEmpty);
    expect(find.text('شناسه یا شماره موبایل معتبر نیست.'), findsOneWidget);

    await tester.enterText(identifier, '۰۸۰۰۰۰۰۱');
    await _tap(tester, 'دریافت کد تأیید');
    expect(api.calls, ['renewal-challenge']);
    expect(api.renewalIdentifier, '08000001');
  });

  testWidgets('a pending payment does not display a renewal confirmation', (
    tester,
  ) async {
    final api = _StubApi()..receipt = 'test-receipt';
    await _open(tester, api);
    await _tap(tester, 'پیگیری پرداخت قبلی');
    const confirmation =
        'تمدید اشتراک تأیید شد؛ شناسهٔ قبلی شما تغییر نکرده است.';
    expect(find.text(confirmation), findsNothing);
    api.paymentStatus = 'confirmed';
    await _tap(tester, 'استعلام وضعیت پرداخت');
    expect(find.text(confirmation), findsOneWidget);
    await _tap(tester, 'پایان');
    expect(api.receipt, isNull);
  });
}
