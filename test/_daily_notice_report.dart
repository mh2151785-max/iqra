// What the daily message's notification actually says. Prints; asserts nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('notice', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    final s = Settings.instance;
    await s.setDailyMessageNotify(true);

    final DateTime now = DateTime(2026, 12, 26, 4, 0);
    final List<DailyMessageAlert> alerts = buildDailyMessageSchedule(
      timesOn: PrayerService.instance.timesOn,
      now: now,
      enabled: true,
      days: 2,
    );
    print('NOTICE count=${alerts.length}');

    final Map<int, String> names = <int, String>{};
    for (final Surah su in await Content.instance.surahs()) {
      names[su.number] = su.nameTashkeel ?? su.name;
    }
    for (final DailyMessageAlert a in alerts) {
      final DateTime day = DateTime(a.at.year, a.at.month, a.at.day);
      final DailyMessage m = messageFor(
        now: a.at,
        today: PrayerService.instance.timesOn(day),
        ayahCount: homeAyahRefs.length,
      );
      final String text =
          ((await Content.instance.ayahAt(m.ayah!.surah, m.ayah!.ayah))?.text ??
                  '')
              .replaceAll('\n', ' ')
              .trim();
      final String head = text.length > 60 ? text.substring(0, 60) : text;
      print('NOTICE ${a.at.hour.toString().padLeft(2, '0')}:${a.at.minute.toString().padLeft(2, '0')} '
          'id=${a.id} title="الرسالة اليومية — ${slotTitle(a.slot)}" '
          'body="$head … ${ayahReference(names[m.ayah!.surah] ?? '', m.ayah!.ayah)}"');
    }

    // Off: nothing at all.
    await s.setDailyMessageNotify(false);
    final List<DailyMessageAlert> off = buildDailyMessageSchedule(
      timesOn: PrayerService.instance.timesOn,
      now: now,
      enabled: s.dailyMessageNotify,
      days: 2,
    );
    print('NOTICE off count=${off.length}');
  });
}
