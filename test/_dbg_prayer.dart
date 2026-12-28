import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/prayer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('dbg', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Settings.instance.setGpsLocation(30.0444, 31.2357);
    // ignore: avoid_print
    print('LAT=${Settings.instance.lat} LNG=${Settings.instance.lng} method=${Settings.instance.method}');
    PrayerService.clock = () => DateTime(2026, 12, 25, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 12, 30));
    PrayerService.instance.compute();
    // ignore: avoid_print
    print('ERR=${PrayerService.instance.error} today=${PrayerService.instance.today} now=${PrayerService.instance.now}');
    // ignore: avoid_print
    print('CURRENT=${PrayerService.instance.current()}');
    // ignore: avoid_print
    print('SLOTS=${PrayerSlot.values}');
  });
}
