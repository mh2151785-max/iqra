// One verse per prayer, and no verse twice in a day.
//
// The per-day cap is gone (27 December): the five prayers are the whole
// schedule, and the pick steps by 20 in an 82-verse set, so the five verses of
// one day are five different verses.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  Map<PrayerSlot, DateTime> times(DateTime day) => <PrayerSlot, DateTime>{
        PrayerSlot.fajr: DateTime(day.year, day.month, day.day, 5, 10),
        PrayerSlot.sunrise: DateTime(day.year, day.month, day.day, 6, 40),
        PrayerSlot.dhuhr: DateTime(day.year, day.month, day.day, 11, 56),
        PrayerSlot.asr: DateTime(day.year, day.month, day.day, 14, 43),
        PrayerSlot.maghrib: DateTime(day.year, day.month, day.day, 17, 2),
        PrayerSlot.isha: DateTime(day.year, day.month, day.day, 18, 25),
      };

  List<DailyMessageAlert> schedule() => buildDailyMessageSchedule(
        timesOn: times,
        now: DateTime(2026, 12, 27, 0, 5),
        enabled: true,
        days: 1,
      );

  test('the alerts are exactly the five prayers, in the day order', () {
    final List<DailyMessageAlert> day = schedule();
    expect(day.length, 5);
    expect(
      day.map((DailyMessageAlert e) => e.slot).toList(),
      MessageSlot.values,
    );
  });

  test('each prayer carries a different verse', () {
    final Set<String> seen = <String>{};
    for (final DailyMessageAlert e in schedule()) {
      final DailyMessage m = messageFor(
        now: e.at,
        today: times(e.at),
        ayahCount: homeAyahRefs.length,
      );
      expect(seen.add('${m.ayah.surah}:${m.ayah.ayah}'), isTrue);
    }
    // ignore: avoid_print
    print('AYAH per-prayer=${seen.toList()}');
  });

  test('every alert is ten minutes after its own prayer', () {
    final Map<PrayerSlot, DateTime> t = times(DateTime(2026, 12, 27));
    for (final DailyMessageAlert e in schedule()) {
      final PrayerSlot prayer = switch (e.slot) {
        MessageSlot.fajr => PrayerSlot.fajr,
        MessageSlot.dhuhr => PrayerSlot.dhuhr,
        MessageSlot.asr => PrayerSlot.asr,
        MessageSlot.maghrib => PrayerSlot.maghrib,
        MessageSlot.isha => PrayerSlot.isha,
      };
      expect(e.at, t[prayer]!.add(const Duration(minutes: 10)));
    }
  });
}
