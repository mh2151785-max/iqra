// The prayer verse's notification: what is scheduled, when, and what is not
// scheduled at all.
//
// The owner replaced the four windows with the five prayers on 27 December: one
// verse per prayer, changing ten minutes after its adhan, and the same verse on
// the home card at the same moment.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';

Map<PrayerSlot, DateTime> _times(DateTime day) => <PrayerSlot, DateTime>{
  PrayerSlot.fajr: DateTime(day.year, day.month, day.day, 5, 10),
  PrayerSlot.sunrise: DateTime(day.year, day.month, day.day, 6, 35),
  PrayerSlot.dhuhr: DateTime(day.year, day.month, day.day, 11, 55),
  PrayerSlot.asr: DateTime(day.year, day.month, day.day, 15, 10),
  PrayerSlot.maghrib: DateTime(day.year, day.month, day.day, 17, 5),
  PrayerSlot.isha: DateTime(day.year, day.month, day.day, 18, 35),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final DateTime now = DateTime(2026, 12, 26, 4, 0);

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  List<DailyMessageAlert> build({
    bool enabled = true,
    int days = 1,
    DateTime? at,
  }) =>
      buildDailyMessageSchedule(
        timesOn: _times,
        now: at ?? now,
        enabled: enabled,
        days: days,
      );

  test('switched off, nothing is scheduled at all', () {
    expect(build(enabled: false), isEmpty);
  });

  test('switched on: one verse per prayer, ten minutes after its adhan', () {
    final List<DailyMessageAlert> a = build();
    expect(a.length, 5);
    final Map<PrayerSlot, DateTime> t = _times(now);
    expect(a[0].slot, MessageSlot.fajr);
    expect(a[0].at, t[PrayerSlot.fajr]!.add(const Duration(minutes: 10)));
    expect(a[1].slot, MessageSlot.dhuhr);
    expect(a[1].at, t[PrayerSlot.dhuhr]!.add(const Duration(minutes: 10)));
    expect(a[2].slot, MessageSlot.asr);
    expect(a[3].slot, MessageSlot.maghrib);
    expect(a[4].slot, MessageSlot.isha);
    expect(a[4].at, t[PrayerSlot.isha]!.add(const Duration(minutes: 10)));
  });

  test('a day with no times schedules nothing: no verse is invented', () {
    final List<DailyMessageAlert> a = buildDailyMessageSchedule(
      timesOn: (DateTime _) => <PrayerSlot, DateTime>{},
      now: now,
      enabled: true,
      days: 2,
    );
    expect(a, isEmpty);
  });

  test('a prayer already past today is not scheduled into the past', () {
    final List<DailyMessageAlert> a = build(at: DateTime(2026, 12, 26, 13, 0));
    expect(a.map((DailyMessageAlert e) => e.slot).toList(),
        <MessageSlot>[MessageSlot.asr, MessageSlot.maghrib, MessageSlot.isha]);
    for (final DailyMessageAlert e in a) {
      expect(e.at.isAfter(DateTime(2026, 12, 26, 13, 0)), isTrue);
    }
  });

  test('the verse for a prayer is the verse the card shows at that moment', () {
    for (final DailyMessageAlert e in build()) {
      expect(slotFor(e.at, _times(e.at)), e.slot);
      final DailyMessage m = messageFor(
        now: e.at,
        today: _times(e.at),
        ayahCount: homeAyahRefs.length,
      );
      expect(m.slot, e.slot);
      final DateTime before = e.at.subtract(const Duration(minutes: 2));
      expect(slotFor(before, _times(before)), isNot(e.slot));
    }
  });

  test('the five verses of one day are five different verses', () {
    final Set<String> seen = <String>{};
    for (final DailyMessageAlert e in build()) {
      final DailyMessage m = messageFor(
        now: e.at,
        today: _times(e.at),
        ayahCount: homeAyahRefs.length,
      );
      expect(seen.add('${m.ayah.surah}:${m.ayah.ayah}'), isTrue,
          reason: 'the same verse arrived twice on ${e.dayKey}');
    }
    // ignore: avoid_print
    print('AYAH five=${seen.toList()}');
  });

  test('before Fajr the night still belongs to Isha', () {
    expect(
      slotFor(DateTime(2026, 12, 26, 3, 0), _times(now)),
      MessageSlot.isha,
    );
  });
}
