// What the card brings: the next seven days from the real path, and the
// year-long repetition answer. Prints; asserts nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/prayer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('report', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    final surahs = await Content.instance.surahs();
    String name(int n) {
      for (final s in surahs) {
        if (s.number == n) return s.nameTashkeel ?? s.name;
      }
      return '?';
    }

    final DateTime start = DateTime(2026, 12, 26);
    for (int d = 0; d < 7; d++) {
      final DateTime day = start.add(Duration(days: d));
      final times = PrayerService.instance.timesOn(day);
      for (final slot in MessageSlot.values) {
        // A moment inside each window, taken from the day's own times.
        final DateTime at = switch (slot) {
          MessageSlot.afterFajr => times[PrayerSlot.fajr]!.add(const Duration(minutes: 20)),
          MessageSlot.daytime => times[PrayerSlot.dhuhr]!,
          MessageSlot.afterMaghrib => times[PrayerSlot.maghrib]!.add(const Duration(minutes: 20)),
          MessageSlot.beforeSleep => times[PrayerSlot.isha]!.add(const Duration(minutes: 20)),
        };
        final m = messageFor(now: at, today: times, ayahCount: homeAyahRefs.length);
        final a = await Content.instance.ayahAt(m.ayah!.surah, m.ayah!.ayah);
        final text = (a?.text ?? '').replaceAll('\n', ' ');
        final head = text.length > 34 ? text.substring(0, 34) : text;
        print('SEVEN ${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')} '
            '${slot.name.padRight(12)} ${name(m.ayah!.surah)} ${m.ayah!.ayah} :: $head');
      }
    }

    // A year, same windows, same function.
    final Map<String, List<int>> seen = <String, List<int>>{};
    for (int d = 0; d < 365; d++) {
      final DateTime day = start.add(Duration(days: d));
      final times = PrayerService.instance.timesOn(day);
      for (final slot in MessageSlot.values) {
        final DateTime at = switch (slot) {
          MessageSlot.afterFajr => times[PrayerSlot.fajr]!.add(const Duration(minutes: 20)),
          MessageSlot.daytime => times[PrayerSlot.dhuhr]!,
          MessageSlot.afterMaghrib => times[PrayerSlot.maghrib]!.add(const Duration(minutes: 20)),
          MessageSlot.beforeSleep => times[PrayerSlot.isha]!.add(const Duration(minutes: 20)),
        };
        final m = messageFor(now: at, today: times, ayahCount: homeAyahRefs.length);
        final key = '${slot.name}:${m.ayah!.surah}:${m.ayah!.ayah}';
        seen.putIfAbsent(key, () => <int>[]).add(d);
      }
    }
    int worstCount = 0;
    int worstGap = 9999;
    String worstKey = '';
    int gapsUnder30 = 0;
    for (final e in seen.entries) {
      final days = e.value;
      if (days.length > worstCount) { worstCount = days.length; worstKey = e.key; }
      for (int i = 1; i < days.length; i++) {
        final gap = days[i] - days[i - 1];
        if (gap < worstGap) worstGap = gap;
        if (gap < 30) {
          gapsUnder30++;
          print('PAIR ${e.key} ${start.add(Duration(days: days[i - 1])).toIso8601String().substring(0, 10)}'
              ' -> ${start.add(Duration(days: days[i])).toIso8601String().substring(0, 10)} gap=$gap'
              ' dayNums=${dayNumber(start.add(Duration(days: days[i - 1])))}/${dayNumber(start.add(Duration(days: days[i])))}');
        }
      }
    }
    print('YEAR set=${homeAyahRefs.length} windows=4 appearances=${seen.length} '
        'worstCount=$worstCount ($worstKey) worstGap=$worstGap days gapsUnder30=$gapsUnder30');

    // Across windows: the same verse seen by the same reader in two different
    // windows, which is the repetition a person actually notices.
    final Map<String, List<String>> byVerse = <String, List<String>>{};
    for (int d = 0; d < 365; d++) {
      final DateTime day = start.add(Duration(days: d));
      final times = PrayerService.instance.timesOn(day);
      for (final slot in MessageSlot.values) {
        final DateTime at = switch (slot) {
          MessageSlot.afterFajr => times[PrayerSlot.fajr]!.add(const Duration(minutes: 20)),
          MessageSlot.daytime => times[PrayerSlot.dhuhr]!,
          MessageSlot.afterMaghrib => times[PrayerSlot.maghrib]!.add(const Duration(minutes: 20)),
          MessageSlot.beforeSleep => times[PrayerSlot.isha]!.add(const Duration(minutes: 20)),
        };
        final m = messageFor(now: at, today: times, ayahCount: homeAyahRefs.length);
        byVerse.putIfAbsent('${m.ayah!.surah}:${m.ayah!.ayah}', () => <String>[]).add('$d/${slot.name}');
      }
    }
    int crossGap = 9999;
    String crossWhat = '';
    for (final e in byVerse.entries) {
      final v = e.value;
      for (int i = 1; i < v.length; i++) {
        final p0 = v[i - 1].split('/');
        final p1 = v[i].split('/');
        if (p0[1] == p1[1]) continue;
        final gap = int.parse(p1[0]) - int.parse(p0[0]);
        if (gap < crossGap) {
          crossGap = gap;
          crossWhat = '${e.key} ${p0[1]}->${p1[1]}';
        }
      }
    }
    print('CROSS windows distinctVerses=${byVerse.length} shortestDifferentWindowGap=$crossGap ($crossWhat)');

    // The same surah twice in one day: not the same ayah, but a reader sees it.
    int daysSameSurah = 0;
    int worstSameSurah = 0;
    String worstSameSurahDay = '';
    for (int d = 0; d < 365; d++) {
      final DateTime day = start.add(Duration(days: d));
      final times = PrayerService.instance.timesOn(day);
      final Map<int, int> perSurah = <int, int>{};
      for (final slot in MessageSlot.values) {
        final DateTime at = switch (slot) {
          MessageSlot.afterFajr => times[PrayerSlot.fajr]!.add(const Duration(minutes: 20)),
          MessageSlot.daytime => times[PrayerSlot.dhuhr]!,
          MessageSlot.afterMaghrib => times[PrayerSlot.maghrib]!.add(const Duration(minutes: 20)),
          MessageSlot.beforeSleep => times[PrayerSlot.isha]!.add(const Duration(minutes: 20)),
        };
        final m = messageFor(now: at, today: times, ayahCount: homeAyahRefs.length);
        perSurah[m.ayah!.surah] = (perSurah[m.ayah!.surah] ?? 0) + 1;
      }
      final int worst = perSurah.values.fold<int>(0, (a, b) => a > b ? a : b);
      if (worst >= 2) daysSameSurah++;
      if (worst > worstSameSurah) {
        worstSameSurah = worst;
        worstSameSurahDay = '${day.year}-${day.month}-${day.day}';
      }
    }
    print('SAME-SURAH daysWithASurahTwice=$daysSameSurah/365 worst=$worstSameSurah ($worstSameSurahDay)');

    // What 1.3.14 shows today.
    final ref = homeAyahForDay(start);
    final a = await Content.instance.ayahAt(ref.surah, ref.ayah);
    print('SHIPPED-1.3.14 today=${name(ref.surah)} ${ref.ayah} :: '
        '${(a?.text ?? '').replaceAll('\n', ' ').substring(0, 40)}');
    final tomorrow = homeAyahForDay(start.add(const Duration(days: 1)));
    print('SHIPPED-1.3.14 tomorrow=${name(tomorrow.surah)} ${tomorrow.ayah}');
  });
}
