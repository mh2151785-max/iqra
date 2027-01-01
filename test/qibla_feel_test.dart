// The qibla's feel: a tick whose period shortens as the bearing approaches, and
// a different shape on the line itself. The owner made it mandatory for a blind
// reader - «لو لقدر الله في حد اعمي يعرف القبله» - so the one property that
// matters is that turning toward the qibla always feels like getting warmer.
import 'package:flutter_test/flutter_test.dart';

import 'package:iqra/core/haptics.dart';

void main() {
  test('the tick gets faster as the bearing approaches', () {
    const List<double> away = <double>[80, 40, 20, 5];
    int previous = 1 << 30;
    for (final double d in away) {
      final ({int periodMs, int tickMs, bool onLine}) f = qiblaFeel(d);
      expect(f.periodMs, lessThan(previous),
          reason: '${d.toStringAsFixed(0)}° must tick faster than the band '
              'before it (${f.periodMs} vs $previous)');
      expect(f.onLine, isFalse, reason: '${d.toStringAsFixed(0)}° is not the line');
      previous = f.periodMs;
    }
  });

  test('the line is a different shape, not a faster tick', () {
    final ({int periodMs, int tickMs, bool onLine}) on = qiblaFeel(0);
    final ({int periodMs, int tickMs, bool onLine}) near = qiblaFeel(5);
    expect(on.onLine, isTrue);
    expect(on.tickMs, greaterThan(near.tickMs),
        reason: 'on the line the pulse is long, so it cannot be mistaken for '
            'the fast tick of approaching');
    expect(on.periodMs, greaterThan(near.periodMs),
        reason: 'and it comes on a slow beat, so standing still is calm');
  });

  test('the bands do not flip sign or leak across zero', () {
    // The shortest arc is what the screen compares, and it is always positive;
    // a negative input must not land in a different band.
    for (final double d in <double>[0, 3, 12, 30, 70]) {
      expect(qiblaFeel(d), qiblaFeel(-d), reason: 'the band depends on the size');
    }
  });

  test('every band has a tick a small motor can render', () {
    for (final double d in <double>[0, 1, 9, 24, 49, 90]) {
      final ({int periodMs, int tickMs, bool onLine}) f = qiblaFeel(d);
      expect(f.tickMs, greaterThanOrEqualTo(18),
          reason: 'shorter than 18 ms is below what a small motor renders');
      expect(f.periodMs, greaterThanOrEqualTo(150),
          reason: 'faster than six a second is a buzz, not a beat');
    }
  });
}
