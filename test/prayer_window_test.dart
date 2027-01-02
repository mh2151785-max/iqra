// A prayer's window closes where the next boundary begins, not an hour after
// its adhan.
//
// The prayer table greyed a row and wrote «انتهى» sixty minutes after the
// adhan. In Cairo that made dhuhr read as finished from 13:00 while asr was
// not until 14:48, and the home screen was still heading the day's verse «آية
// صلاة الظهر». Two screens, one moment, two answers. The window is the only
// one that is true.
import 'package:flutter_test/flutter_test.dart';

import 'package:iqra/data/prayer.dart';

void main() {
  // Cairo, a winter day: the audit's own numbers.
  final Map<PrayerSlot, DateTime> times = <PrayerSlot, DateTime>{
    PrayerSlot.fajr: DateTime(2026, 1, 2, 5, 30),
    PrayerSlot.sunrise: DateTime(2026, 1, 2, 6, 52),
    PrayerSlot.dhuhr: DateTime(2026, 1, 2, 12, 2),
    PrayerSlot.asr: DateTime(2026, 1, 2, 14, 48),
    PrayerSlot.maghrib: DateTime(2026, 1, 2, 17, 12),
    PrayerSlot.isha: DateTime(2026, 1, 2, 18, 42),
  };

  test('dhuhr is still open at 13:00, an hour after its adhan', () {
    expect(
        prayerWindowClosed(
            PrayerSlot.dhuhr, times, DateTime(2026, 1, 2, 13, 0)),
        isFalse,
        reason: 'asr is at 14:48, so dhuhr can still be prayed');
  });

  test('dhuhr closes at asr, not at 13:02', () {
    expect(
        prayerWindowClosed(
            PrayerSlot.dhuhr, times, DateTime(2026, 1, 2, 14, 47)),
        isFalse);
    expect(
        prayerWindowClosed(
            PrayerSlot.dhuhr, times, DateTime(2026, 1, 2, 14, 48)),
        isTrue);
  });

  test('fajr closes at sunrise', () {
    expect(
        prayerWindowClosed(
            PrayerSlot.fajr, times, DateTime(2026, 1, 2, 6, 51)),
        isFalse);
    expect(
        prayerWindowClosed(
            PrayerSlot.fajr, times, DateTime(2026, 1, 2, 6, 52)),
        isTrue,
        reason: 'the dawn window ends where الشروق begins');
  });

  test('asr closes at maghrib and maghrib at isha', () {
    expect(
        prayerWindowClosed(
            PrayerSlot.asr, times, DateTime(2026, 1, 2, 17, 11)),
        isFalse);
    expect(
        prayerWindowClosed(
            PrayerSlot.asr, times, DateTime(2026, 1, 2, 17, 12)),
        isTrue);
    expect(
        prayerWindowClosed(
            PrayerSlot.maghrib, times, DateTime(2026, 1, 2, 18, 41)),
        isFalse);
    expect(
        prayerWindowClosed(
            PrayerSlot.maghrib, times, DateTime(2026, 1, 2, 18, 42)),
        isTrue);
  });

  test('isha runs to the next fajr, so late at night it is still open', () {
    expect(
        prayerWindowClosed(
            PrayerSlot.isha, times, DateTime(2026, 1, 2, 23, 59)),
        isFalse,
        reason: 'this day holds no next fajr, so its window is not known to '
            'be over and the row must not say it is');
  });

  test('sunrise is a boundary, not a prayer: it never reads as closed', () {
    expect(
        prayerWindowClosed(
            PrayerSlot.sunrise, times, DateTime(2026, 1, 2, 20, 0)),
        isFalse);
    expect(prayerWindowEnds(PrayerSlot.sunrise, times),
        times[PrayerSlot.dhuhr]);
  });
}
