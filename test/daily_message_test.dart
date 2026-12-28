// The daily message changes with the clock and does not repeat annoyingly.
//
// The windows are the day's own prayers, so these tests pin a day and move the
// clock through it rather than asserting fixed hours: a message that changes at
// 08:00 in December is wrong in June.
//
// It was four windows cut from the prayer times until 27 December; the owner
// replaced them with the five prayers, each verse starting ten minutes after
// its adhan. These tests follow the five.
import 'package:flutter_test/flutter_test.dart';

import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/prayer.dart';

Map<PrayerSlot, DateTime> timesOn(DateTime day) => <PrayerSlot, DateTime>{
      PrayerSlot.fajr: DateTime(day.year, day.month, day.day, 5, 12),
      PrayerSlot.sunrise: DateTime(day.year, day.month, day.day, 6, 40),
      PrayerSlot.dhuhr: DateTime(day.year, day.month, day.day, 11, 56),
      PrayerSlot.asr: DateTime(day.year, day.month, day.day, 15, 4),
      PrayerSlot.maghrib: DateTime(day.year, day.month, day.day, 17, 2),
      PrayerSlot.isha: DateTime(day.year, day.month, day.day, 18, 25),
    };

void main() {
  final DateTime day = DateTime(2026, 12, 26);

  test('each window opens ten minutes after its own adhan', () {
    final Map<PrayerSlot, DateTime> t = timesOn(day);
    // Fajr is at 05:12, so 05:21 is still the night before it.
    expect(slotFor(DateTime(2026, 12, 26, 5, 21), t), MessageSlot.isha);
    expect(slotFor(DateTime(2026, 12, 26, 5, 23), t), MessageSlot.fajr);
    expect(slotFor(DateTime(2026, 12, 26, 6, 41), t), MessageSlot.fajr,
        reason: 'sunrise does not open a window of its own');
    expect(slotFor(DateTime(2026, 12, 26, 12, 5), t), MessageSlot.fajr);
    expect(slotFor(DateTime(2026, 12, 26, 12, 7), t), MessageSlot.dhuhr);
    expect(slotFor(DateTime(2026, 12, 26, 15, 20), t), MessageSlot.asr);
    expect(slotFor(DateTime(2026, 12, 26, 17, 15), t), MessageSlot.maghrib);
    expect(slotFor(DateTime(2026, 12, 26, 18, 40), t), MessageSlot.isha);
  });

  test('the hours before Fajr belong to the night before', () {
    final Map<PrayerSlot, DateTime> t = timesOn(day);
    expect(slotFor(DateTime(2026, 12, 26, 1, 0), t), MessageSlot.isha);
    expect(slotFor(DateTime(2026, 12, 26, 4, 0), t), MessageSlot.isha);
  });

  test('without computed times the night verse still shows', () {
    const Map<PrayerSlot, DateTime> none = <PrayerSlot, DateTime>{};
    for (final int hour in <int>[1, 6, 12, 18, 22]) {
      expect(slotFor(DateTime(2026, 12, 26, hour, 0), none), MessageSlot.isha,
          reason: 'a cold start with no location shows a verse, not nothing');
    }
  });

  test('the message changes as the day moves through its prayers', () {
    final Map<PrayerSlot, DateTime> t = timesOn(day);
    final List<DailyMessage> seen = <DailyMessage>[
      for (final int hour in <int>[5, 9, 15, 17, 21])
        messageFor(
          now: DateTime(2026, 12, 26, hour, 30),
          today: t,
          ayahCount: homeAyahRefs.length,
        ),
    ];
    final List<int> indices = seen.map((DailyMessage m) => m.index).toList();
    // ignore: avoid_print
    print('DAILY slots=${seen.map((DailyMessage m) => '${m.slot.name}:${m.index}').toList()}');
    expect(indices.toSet().length, greaterThan(1),
        reason: 'a message that never changes is not a daily message');
    expect(seen.first.slot, MessageSlot.fajr);
    expect(seen.last.slot, MessageSlot.isha);
  });

  test('the same prayer on the same day is the same message', () {
    final Map<PrayerSlot, DateTime> t = timesOn(day);
    DailyMessage at(int minute) => messageFor(
          now: DateTime(2026, 12, 26, 12, minute),
          today: t,
          ayahCount: homeAyahRefs.length,
        );
    expect(at(7).index, at(59).index);
    expect(at(7).dayKey, '2026-12-26');
  });

  test('the rotation does not come back to the same verse for weeks', () {
    final Map<PrayerSlot, DateTime> t = timesOn(day);
    final List<String> seen = <String>[];
    for (int d = 0; d < 30; d++) {
      final DateTime when = DateTime(2026, 12, 26).add(Duration(days: d));
      final DailyMessage m = messageFor(
        now: DateTime(when.year, when.month, when.day, 12, 0),
        today: timesOn(when),
        ayahCount: homeAyahRefs.length,
      );
      seen.add('${m.ayah.surah}:${m.ayah.ayah}');
    }
    // ignore: avoid_print
    print('DAILY 30 noon messages: ${seen.toSet().length} distinct of 30');
    expect(seen.toSet().length, 30,
        reason: 'no verse repeats inside a month at the same window');
  });

  test('the five prayers of one day never share an entry', () {
    final Map<PrayerSlot, DateTime> t = timesOn(day);
    final List<int> indices = <int>[
      for (final int hour in <int>[5, 12, 15, 17, 21])
        messageFor(
          now: DateTime(2026, 12, 26, hour, 30),
          today: t,
          ayahCount: homeAyahRefs.length,
        ).index,
    ];
    expect(indices.toSet().length, 5,
        reason: 'two prayers of one day showing the same verse reads as a bug');
  });

  test('the day number survives a clock change', () {
    // Egypt springs forward on the last Friday of April: 2027-04-30 is 23 hours
    // long, and 2027-05-01 must still be the next day.
    final int a = dayNumber(DateTime(2027, 4, 30, 6));
    final int b = dayNumber(DateTime(2027, 5, 1, 6));
    expect(b - a, 1, reason: 'the day after a clock change is still one day on');
    // And the card therefore moves.
    final Map<PrayerSlot, DateTime> day = <PrayerSlot, DateTime>{
      PrayerSlot.fajr: DateTime(2027, 4, 30, 4, 30),
    };
    final DailyMessage m1 = messageFor(
      now: DateTime(2027, 4, 30, 6),
      today: day,
      ayahCount: homeAyahRefs.length,
    );
    final DailyMessage m2 = messageFor(
      now: DateTime(2027, 5, 1, 6),
      today: day,
      ayahCount: homeAyahRefs.length,
    );
    expect(m2.ayah.ayah, isNot(m1.ayah.ayah));
  });
}
