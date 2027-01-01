// Every city and country the picker offers, in the language it is offered in.
//
// The list is Arabic because the shipped app's is, and a person reading English
// should not have to read «الدار البيضاء» to know which city he is picking. The
// maps are the answer; this walks the list itself so a city added tomorrow
// cannot ship with its Arabic name showing in an English screen.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';

bool _hasArabic(String s) =>
    s.runes.any((int r) => r >= 0x0600 && r <= 0x06FF);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  test('every city in the picker has an English name', () {
    final List<String> missing = <String>[];
    final List<String> arabic = <String>[];
    for (final City c in kCities) {
      final String? en = Settings.kCitiesEn[c.name];
      if (en == null || en.trim().isEmpty) {
        missing.add(c.name);
      } else if (_hasArabic(en)) {
        arabic.add(en);
      }
    }
    expect(missing, isEmpty, reason: 'no English name for $missing');
    expect(arabic, isEmpty, reason: 'still Arabic: $arabic');
  });

  test('every country in the picker has an English name', () {
    final Set<String> countries = kCities.map((City c) => c.country).toSet();
    final List<String> missing = <String>[];
    for (final String country in countries) {
      final String? en = Settings.kCountriesEn[country];
      if (en == null || en.trim().isEmpty) missing.add(country);
    }
    expect(missing, isEmpty, reason: 'no English name for $missing');
  });

  test('the picker names the city in the language the app is in', () async {
    await Settings.instance.setCity(
      kCities.firstWhere((City c) => c.name == 'الدار البيضاء'),
    );
    expect(Settings.instance.cityNameLocalized, 'الدار البيضاء');
    await Settings.instance.setLanguage('en');
    expect(Settings.instance.cityNameLocalized, 'Casablanca');
    expect(Settings.instance.cityCountryLocalized, 'Morocco');
    await Settings.instance.setLanguage('ar');
  });
}
