// The qibla's feel: three states and no more. The owner made it mandatory for a
// blind reader - «لو لقدر الله في حد اعمي يعرف القبله» - and then turned down the
// first design as too much to decode: «الاهتزاز بقي كتير او وصعب الفهم فا مش
// نعرف». So the property to prove is that each state can be said in one
// sentence, and that the phone is silent until it has something to say.
import 'package:flutter_test/flutter_test.dart';

import 'package:iqra/core/haptics.dart';

void main() {
  test('far away the phone says nothing', () {
    for (final double d in <double>[13, 20, 45, 90, 180]) {
      final ({int periodMs, int tickMs, bool silent}) f = qiblaFeel(d);
      expect(f.silent, isTrue,
          reason: '${d.toStringAsFixed(0)}° must be silence, not a rhythm');
    }
  });

  test('close, it ticks - and the tick means only "you are near"', () {
    for (final double d in <double>[5, 8, 11, 12]) {
      final ({int periodMs, int tickMs, bool silent}) f = qiblaFeel(d);
      expect(f.silent, isFalse, reason: '${d.toStringAsFixed(0)}° is near');
      expect(f.tickMs, lessThanOrEqualTo(25),
          reason: 'a gentle tick, not a pulse');
      expect(f.periodMs, inInclusiveRange(400, 700),
          reason: 'twice a second: a beat a person can follow without counting');
    }
  });

  test('on the line, one clear pulse that repeats slowly', () {
    for (final double d in <double>[0, 2, 4]) {
      final ({int periodMs, int tickMs, bool silent}) f = qiblaFeel(d);
      expect(f.silent, isFalse);
      expect(f.tickMs, greaterThanOrEqualTo(100),
          reason: 'long enough to be unmistakable against the near tick');
      expect(f.periodMs, greaterThanOrEqualTo(1500),
          reason: 'a calm repeat while he stays, never a machine gun');
    }
  });

  test('the three states are distinguishable, and in order', () {
    final ({int periodMs, int tickMs, bool silent}) far = qiblaFeel(40);
    final ({int periodMs, int tickMs, bool silent}) near = qiblaFeel(8);
    final ({int periodMs, int tickMs, bool silent}) line = qiblaFeel(1);
    expect(far.silent, isTrue);
    expect(near.silent, isFalse);
    expect(line.silent, isFalse);
    expect(line.tickMs, greaterThan(near.tickMs),
        reason: 'the line is a different shape, not a faster tick');
    expect(line.periodMs, greaterThan(near.periodMs),
        reason: 'and it is slower, so standing still is calm');
  });

  test('the band depends on the size of the angle, not its sign', () {
    for (final double d in <double>[0, 3, 8, 30]) {
      expect(qiblaFeel(d), qiblaFeel(-d));
    }
  });
}
