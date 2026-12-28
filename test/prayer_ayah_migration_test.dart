// Moving an install from the four windows to the one switch.
//
// The owner replaced the four per-window switches with a single one on
// 27 December. Two cases matter and both are here: an install that had a window
// on keeps the verse on, and an install that had all four off stays off. The
// old key is removed either way.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a window was on: the switch comes out on, and the old key is gone',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'daily_windows': 'afterFajr,beforeSleep',
      'daily_notify': false,
    });
    await Settings.instance.init();
    await Settings.instance.migrateDailyMessageWindows();
    expect(Settings.instance.prayerAyahNotify, isTrue);
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.containsKey('daily_windows'), isFalse);
  });

  test('all four were off: the switch comes out off', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'daily_windows': '',
      'daily_notify': true,
    });
    await Settings.instance.init();
    await Settings.instance.migrateDailyMessageWindows();
    expect(Settings.instance.prayerAyahNotify, isFalse);
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.containsKey('daily_windows'), isFalse);
  });

  test('nothing stored: the switch keeps whatever it had', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{'daily_notify': true});
    await Settings.instance.init();
    await Settings.instance.migrateDailyMessageWindows();
    expect(Settings.instance.prayerAyahNotify, isTrue);
  });
}
