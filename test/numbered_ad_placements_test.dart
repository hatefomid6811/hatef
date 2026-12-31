import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatef_mobile/widgets/ad_placements.dart';

void main() {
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
