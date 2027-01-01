// The three numbers on the qibla screen and the mark on the dial come from the
// same two values, and this test is what says so. It exists because a frame was
// read as «القبلة ١٣٦، الهاتف ١٤٠، الفارق ٣٢» - which cannot all be true - and
// the only way to settle that is arithmetic, not argument.
import 'package:flutter_test/flutter_test.dart';

import 'package:iqra/core/geomagnetic.dart';

void main() {
  test('a phone 4 degrees from the qibla reads a difference of 4', () {
    expect(qiblaMarkerAngle(136, 140).abs(), closeTo(4, 0.001));
  });

  test('a phone on the qibla reads zero and the mark is under the pointer', () {
    expect(qiblaMarkerAngle(136, 136), closeTo(0, 0.001));
  });

  test('the mark and the printed difference are one number', () {
    // Every combination, including the ones that cross north, where the two
    // used to disagree: the shortest arc is what both must use.
    for (final double bearing in <double>[0, 45, 136, 200, 359]) {
      for (final double heading in <double>[0, 3, 104, 136, 140, 358]) {
        final double mark = qiblaMarkerAngle(bearing, heading);
        // The screen's own arithmetic, written out again here: if the two ever
        // stop agreeing, one of them is wrong and this fails.
        double wrap(double d) {
          double v = d % 360;
          if (v > 180) v -= 360;
          if (v <= -180) v += 360;
          return v;
        }

        final double printed = wrap(bearing - heading).abs();
        expect(mark.abs(), closeTo(printed, 0.001),
            reason: 'bearing $bearing, heading $heading: the mark at $mark '
                'must sit at the difference the line prints ($printed)');
      }
    }
  });

  test('the 1.3.42 frame explained: 136 and 104 give 32, and the mark agrees',
      () {
    // That is what the screen said and what it drew. 140 would have given 4.
    expect(qiblaMarkerAngle(136, 104), closeTo(32, 0.001));
    expect(qiblaMarkerAngle(136, 140), closeTo(-4, 0.001));
  });
}
