// The bearing itself, against known references.
//
// The screen's feel is his to judge; the arithmetic is not a matter of taste. For
// a fixed place the great-circle initial bearing to the Kaaba has a published
// value, and these cases hold the app's own function against five of them. If the
// number on the dial is wrong, it is wrong here first.
import 'package:flutter_test/flutter_test.dart';

import 'package:iqra/core/geomagnetic.dart';
import 'package:iqra/ui/prayer_page.dart' show qiblaBearing;

void main() {
  // Place, and the bearing to the Kaaba as published for it.
  const List<(String, double, double, double)> places =
      <(String, double, double, double)>[
    ('Cairo', 30.0444, 31.2357, 136.14),
    ('Istanbul', 41.0082, 28.9784, 151.62),
    ('London', 51.5074, -0.1278, 118.99),
    ('New York', 40.7128, -74.0060, 58.48),
    ('Jakarta', -6.2088, 106.8456, 295.15),
  ];

  for (final (String name, double lat, double lng, double want) in places) {
    test('the bearing from $name is $want degrees', () {
      expect(qiblaBearing(lat, lng), closeTo(want, 0.5),
          reason: '$name faces the qibla at $want degrees from true north');
    });
  }

  test('standing at the Kaaba gives no direction at all', () {
    final double b = qiblaBearing(21.4224779, 39.8251832);
    expect(b < 0.5 || b > 359.5, isTrue,
        reason: 'the bearing from the Kaaba to itself is degenerate, and must '
            'not read as a direction to walk');
  });

  test('the magnetic correction is added, and wraps', () {
    // Cairo's declination is about 4.5 degrees east: magnetic 131.6 is true 136.1.
    expect(trueHeadingFrom(131.6, 4.5), closeTo(136.1, 0.01));
    expect(trueHeadingFrom(357, 4.5), closeTo(1.5, 0.01),
        reason: 'a heading that crosses north must not read as 361');
    expect(trueHeadingFrom(100, null), closeTo(100, 0.001),
        reason: 'with no declination the reading is the magnetic one, and the '
            'screen says so rather than pretending');
  });
}
