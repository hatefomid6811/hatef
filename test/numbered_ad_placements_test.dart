import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/widgets/ad_placements.dart';

void main() {
  test('numbered ads share a pending request and avoid duplicate reloads', () async {
    var now = DateTime.utc(2026);
    var calls = 0;
    final response = Completer<Map<String, dynamic>>();
    final feed = AdPlacementFeed(() {
      calls++;
      return response.future;
    }, now: () => now);
    final first = feed.load();
    expect(feed.load(), same(first));
    response.complete({'D7': 1});
    expect(await first, {'D7': 1});
    expect(await feed.load(), {'D7': 1});
    expect(calls, 1);
    now = now.add(AdPlacementFeed.refreshInterval);
    expect(await feed.load(), {'D7': 1});
    expect(calls, 2);
  });

  test('transient failures retain good ads briefly and back off', () async {
    var now = DateTime.utc(2026);
    var calls = 0;
    final feed = AdPlacementFeed(() async {
      if (++calls > 1) throw StateError('HTTP 429');
      return {'D7': 1};
    }, now: () => now);
    expect(await feed.load(), {'D7': 1});
    now = now.add(AdPlacementFeed.refreshInterval);
    expect(await feed.load(), {'D7': 1});
    expect(await feed.load(), {'D7': 1});
    expect(calls, 2);
    now = now.add(const Duration(seconds: 89));
    expect(await feed.load(), {'D7': 1});
    now = now.add(const Duration(seconds: 1));
    expect(await feed.load(), isEmpty);
    expect(calls, 3);
  });

  test('successful empty response removes previous campaigns', () async {
    var now = DateTime.utc(2026);
    var result = <String, dynamic>{'D7': 1};
    final feed = AdPlacementFeed(() async => result, now: () => now);
    expect(await feed.load(), {'D7': 1});
    now = now.add(AdPlacementFeed.refreshInterval);
    result = {};
    expect(await feed.load(), isEmpty);
  });
  test('left circles share right, top, left slide entry', () {
    for (final code in ['D1', 'D4', 'D7', 'D10', 'D13']) {
      expect(List.generate(3, (i) => adSlideEntry(code, i)),
          const [Offset(1, 0), Offset(0, -1), Offset(-1, 0)]);
    }
    for (final code in ['D2', 'D3', 'M1', 'S1', 'S2']) {
      expect(List.generate(3, (i) => adSlideEntry(code, i)),
          List.filled(3, Offset.zero));
    }
  });
}
