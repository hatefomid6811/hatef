import 'package:flutter_test/flutter_test.dart';
import '../lib/services/subscription_contract.dart';

Map<String, dynamic> publishedBundle() => {
  'published': true,
  'version': List.filled(64, 'a').join(),
  'documents': {
    for (final key in SubscriptionContract.titles.keys)
      key: <String, dynamic>{'text': 'متن مصوب'},
  },
};

void main() {
  test('offline and server drafts do not have an acceptance version', () {
    expect(SubscriptionContract.draft.version, isNull);
    expect(SubscriptionContract.draft.documents.length, 3);
    final response = publishedBundle()
      ..['published'] = false
      ..['version'] = null;
    expect(SubscriptionContract.fromJson(response).version, isNull);
  });

  test('only a complete, published bundle supplies an acceptance version', () {
    final response = publishedBundle();
    expect(SubscriptionContract.fromJson(response).version, response['version']);
    (response['documents'] as Map).remove('sla');
    expect(() => SubscriptionContract.fromJson(response), throwsFormatException);
    final withoutVersion = publishedBundle()..['version'] = 'old';
    expect(() => SubscriptionContract.fromJson(withoutVersion), throwsFormatException);
  });
}
