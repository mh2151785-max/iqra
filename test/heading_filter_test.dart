// The compass needle's smoothing, measured rather than described.
//
// Two numbers decide whether a needle feels right: how long it takes to arrive
// when the phone turns (settle), and how much it trembles while the phone is
// still (jitter). A fixed weight per sample cannot be good at both, which is
// why the needle now uses a One Euro filter. These tests pin the comparison
// against the fixed weight the app used before, at the same 60 ms poll.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/core/geomagnetic.dart';

const Duration step = Duration(milliseconds: 60);

/// The old rule: one weight per sample, chosen by how far the reading moved.
double fixedAlpha(double previous, double sample) {
  double d = (sample - previous) % 360;
  if (d > 180) d -= 360;
  if (d < -180) d += 360;
  final double delta = d.abs();
  final double alpha = delta > 25 ? 0.55 : (delta > 6 ? 0.40 : 0.35);
  return (previous + d * alpha + 360) % 360;
}

double signed(double a) => a > 180 ? a - 360 : a;

void main() {
  test('settle: a 30 degree turn arrives faster than the fixed weight', () {
    // Fixed weight.
    double f = 0;
    int fixedSteps = 0;
    while (signed(30 - f).abs() > 3 && fixedSteps < 200) {
      f = fixedAlpha(f, 30);
      fixedSteps++;
    }
    // One Euro.
    final HeadingFilter filter = HeadingFilter();
    filter.apply(0, step);
    double e = 0;
    int euroSteps = 0;
    while (signed(30 - e).abs() > 3 && euroSteps < 200) {
      e = filter.apply(30, step);
      euroSteps++;
    }
    // ignore: avoid_print
    print('SETTLE fixed=${fixedSteps}steps (${fixedSteps * 60}ms) '
        'oneEuro=${euroSteps}steps (${euroSteps * 60}ms)');
    expect(euroSteps, lessThan(fixedSteps),
        reason: 'the whole point of the adaptive cutoff is that a turn passes '
            'through faster than a fixed weight allows');
  });

  test('jitter: a still phone is no noisier than before', () {
    final math.Random rnd = math.Random(7);
    const double truth = 137;
    const double sigma = 0.4;
    double sample() => truth + (rnd.nextDouble() * 2 - 1) * sigma * 1.7;

    // Fixed weight, after it has settled.
    double f = truth;
    for (int i = 0; i < 60; i++) {
      f = fixedAlpha(f, sample());
    }
    final List<double> fixedOut = <double>[];
    for (int i = 0; i < 300; i++) {
      f = fixedAlpha(f, sample());
      fixedOut.add(signed(f - truth));
    }

    // One Euro, same samples' distribution.
    final HeadingFilter filter = HeadingFilter();
    for (int i = 0; i < 60; i++) {
      filter.apply(sample(), step);
    }
    final List<double> euroOut = <double>[];
    for (int i = 0; i < 300; i++) {
      euroOut.add(signed(filter.apply(sample(), step) - truth));
    }

    double sd(List<double> v) {
      final double m = v.reduce((a, b) => a + b) / v.length;
      final double s =
          v.map((double x) => (x - m) * (x - m)).reduce((a, b) => a + b) /
              v.length;
      return math.sqrt(s);
    }

    // ignore: avoid_print
    print('JITTER fixed=${sd(fixedOut).toStringAsFixed(3)}deg '
        'oneEuro=${sd(euroOut).toStringAsFixed(3)}deg');
    expect(sd(euroOut), lessThanOrEqualTo(sd(fixedOut) * 1.05),
        reason: 'the owner rejected a needle that trades jitter for speed; the '
            'adaptive cutoff has to keep the still reading as quiet as before');
  });
}
