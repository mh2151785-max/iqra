// The default alert mode: a fresh install reads أذان for every prayer, an
// install that has already chosen keeps what it chose.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a fresh install reads the adhan for all five prayers', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    final Map<String, AdhanMode> m = Settings.instance.adhanModes;
    expect(m.length, 5);
    for (final MapEntry<String, AdhanMode> e in m.entries) {
      expect(e.value, AdhanMode.adhan, reason: '${e.key} should be أذان');
    }
    // And nothing was written: the default is read, not stamped into storage.
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getString('adhan_modes'), isNull);
  });

  test('an install from before the modes keeps its own answer', () async {
    // He had Fajr on and Dhuhr off in the old single switch: that becomes
    // vibrate and silent, and the new default does not touch it.
    SharedPreferences.setMockInitialValues(<String, Object>{
      'alerts': 'fajr:1,dhuhr:0,asr:1,maghrib:1,isha:0',
    });
    await Settings.instance.init();
    final Map<String, AdhanMode> m = Settings.instance.adhanModes;
    expect(m['fajr'], AdhanMode.vibrate);
    expect(m['dhuhr'], AdhanMode.silent);
    expect(m['isha'], AdhanMode.silent);
  });

  test('a chosen mode is never overwritten', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'adhan_modes': 'fajr:vibrate,dhuhr:vibrate,asr:adhan,maghrib:silent,isha:adhan',
    });
    await Settings.instance.init();
    final Map<String, AdhanMode> m = Settings.instance.adhanModes;
    expect(m['fajr'], AdhanMode.vibrate);
    expect(m['maghrib'], AdhanMode.silent);
    await Settings.instance.setAdhanMode('fajr', AdhanMode.vibrate);
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.getString('adhan_modes'), contains('fajr:vibrate'));
  });
}
