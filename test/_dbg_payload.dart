import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  test('count the payload', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 28, 1, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 28, 1, 5));
    PrayerService.instance.compute();
    await Settings.instance.setSalawatEnabled(true);
    for (final int m in <int>[60, 540, 780, 1080, 1380]) {
      await Settings.instance.addSalawatTime(m);
    }
    final now = DateTime(2026, 12, 28, 1, 5);
    final items = buildPrayerSchedule(
      timesOn: PrayerService.instance.timesOn,
      modes: Settings.instance.adhanModes,
      now: now,
      days: 60,
    );
    final times = Settings.instance.salawatTimes;
    final salawat = times.length * 60;
    // ignore: avoid_print
    print('DBGPAYLOAD prayers=${items.length} salawatTimes=${times.length} '
        'salawatAlarms=$salawat dailyPerDay=? total>=${items.length + salawat}');
    await Settings.instance.clearSalawatTimes();
  });
}
