// Item 11: the times the app actually computes, printed so they can be set
// beside an independent reference minute by minute.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/data/daily_message.dart';

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('prayer times', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    final Settings s = Settings.instance;
    // ignore: avoid_print
    print('PLACE ${s.cityName} lat ${s.lat} lng ${s.lng} method ${s.method} '
        'tz ${s.effectiveTimeZone}');

    for (final String d in <String>['2026-12-29', '2027-01-15', '2027-07-01']) {
      final DateTime day = DateTime.parse(d);
      final Map<PrayerSlot, DateTime> t = PrayerService.instance.timesOn(day);
      // ignore: avoid_print
      print('DAY $d fajr ${_hhmm(t[PrayerSlot.fajr]!)} '
          'sunrise ${_hhmm(t[PrayerSlot.sunrise]!)} '
          'dhuhr ${_hhmm(t[PrayerSlot.dhuhr]!)} '
          'asr ${_hhmm(t[PrayerSlot.asr]!)} '
          'maghrib ${_hhmm(t[PrayerSlot.maghrib]!)} '
          'isha ${_hhmm(t[PrayerSlot.isha]!)}');
    }

    // The ayah: exactly ten minutes after the adhan, per slot.
    final DateTime day = DateTime(2026, 12, 29);
    final Map<PrayerSlot, DateTime> t = PrayerService.instance.timesOn(day);
    final List<DailyMessageAlert> alerts = buildDailyMessageSchedule(
      timesOn: PrayerService.instance.timesOn,
      now: day.add(const Duration(minutes: 1)),
      enabled: true,
      days: 1,
    );
    for (final DailyMessageAlert a in alerts) {
      final DateTime adhan = t[prayerOf(a.slot)]!;
      // ignore: avoid_print
      print('AYAH ${a.slot.name} adhan ${_hhmm(adhan)} at ${_hhmm(a.at)} '
          'diff ${a.at.difference(adhan).inMinutes} min');
    }
    // ignore: avoid_print
    print('SALAWAT minutes ${s.salawatTimes} enabled ${s.salawatEnabled}');
    for (final int m in s.salawatTimes) {
      final DateTime at =
          DateTime(day.year, day.month, day.day).add(Duration(minutes: m));
      // ignore: avoid_print
      print('SALAWAT at ${_hhmm(at)} (minute $m)');
    }
  });
}
