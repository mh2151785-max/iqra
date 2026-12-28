// «الآن» is a grace, not a window.
//
// Isha's adhan at 18:26 left the row reading «الآن» at 19:27, an hour later,
// because the state was bound to the whole window between one adhan and the
// next. It now runs from the adhan to the adhan plus fifteen minutes, and never
// past the next prayer.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/prayer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  PrayerService at(DateTime when) {
    PrayerService.clock = () => when;
    final PrayerService p = PrayerService.instance;
    p.debugSetNow(when);
    p.compute();
    return p;
  }

  test('the grace is fifteen minutes, one named constant', () {
    expect(PrayerService.currentGrace, const Duration(minutes: 15));
  });

  test('Isha is current at its adhan and ends fifteen minutes later', () {
    final DateTime adhan = PrayerService.instance.today[PrayerSlot.isha] ??
        (at(DateTime(2026, 12, 26, 12)).today[PrayerSlot.isha]!);
    for (final (String label, Duration offset, PrayerSlot? want) in <
        (String, Duration, PrayerSlot?)>[
      ('at the adhan', Duration.zero, PrayerSlot.isha),
      ('14:59 later', const Duration(minutes: 14, seconds: 59), PrayerSlot.isha),
      ('15:01 later', const Duration(minutes: 15, seconds: 1), null),
      ('an hour later', const Duration(minutes: 60), null),
    ]) {
      final PrayerService p = at(adhan.add(offset));
      // ignore: avoid_print
      print('ISHA $label -> ${p.current()}');
      expect(p.current(), want, reason: label);
    }
  });

  test('the state ends at the grace, and never later than the next boundary',
      () {
    final PrayerService p = at(DateTime(2026, 12, 26, 12));
    final DateTime fajr = p.today[PrayerSlot.fajr]!;
    final DateTime sunrise = p.today[PrayerSlot.sunrise]!;
    final Duration window = sunrise.difference(fajr);
    final DateTime grace = fajr.add(PrayerService.currentGrace);
    final DateTime ends = grace.isBefore(sunrise) ? grace : sunrise;
    // ignore: avoid_print
    print('FAJR window=$window graceEnds=$grace endsAt=$ends');
    expect(at(ends.subtract(const Duration(seconds: 1))).current(),
        PrayerSlot.fajr);
    expect(at(ends.add(const Duration(seconds: 1))).current(), isNull,
        reason: 'the row must be over at the earlier of the grace and the '
            'next boundary');
  });

  test('every prayer starts current at its adhan and is over after the grace',
      () {
    final PrayerService base = at(DateTime(2026, 12, 26, 12));
    for (final PrayerSlot slot in PrayerSlot.values) {
      if (slot == PrayerSlot.sunrise) continue;
      final DateTime adhan = base.today[slot]!;
      final PrayerService p = at(adhan.add(const Duration(seconds: 30)));
      // ignore: avoid_print
      print('SLOT ${slot.name} at+30s current=${p.current()}');
      expect(p.current(), slot, reason: '${slot.name} at its adhan');
      final PrayerService after =
          at(adhan.add(const Duration(minutes: 15, seconds: 30)));
      expect(after.current(), isNot(slot),
          reason: '${slot.name} must not still be current after the grace');
    }
  });

  test('across midnight the state is recomputed, not carried over', () {
    final PrayerService late = at(DateTime(2026, 12, 26, 23, 59));
    expect(late.current(), isNull);
    final PrayerService early = at(DateTime(2026, 12, 27, 0, 1));
    expect(early.current(), isNull,
        reason: 'before Fajr nothing is current, on either side of midnight');
    final PrayerService atFajr =
        at(PrayerService.instance.today[PrayerSlot.fajr]!.add(const Duration(minutes: 1)));
    expect(atFajr.current(), PrayerSlot.fajr);
  });
}
