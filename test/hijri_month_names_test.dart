// The twelve hijri months in both languages, and the two paths that show them.
//
// The home card and the calendar page named the same month two ways in the same
// English app: the card said «Rajab» because the formatter held an English
// twelve, and the page said «رجب» because it read an Arabic-only table. One
// table now, one function over it, and these cases hold both screens to it.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/format.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/hijri_date.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  const List<String> en = <String>[
    'Muharram',
    'Safar',
    'Rabi al-Awwal',
    'Rabi al-Thani',
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qa'dah",
    'Dhu al-Hijjah',
  ];
  const List<String> ar = <String>[
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  test('all twelve months in Arabic', () async {
    await Settings.instance.setLanguage('ar');
    for (int m = 1; m <= 12; m++) {
      expect(hijriMonthName(m), ar[m - 1], reason: 'month $m');
    }
  });

  test('all twelve months in English', () async {
    await Settings.instance.setLanguage('en');
    for (int m = 1; m <= 12; m++) {
      expect(hijriMonthName(m), en[m - 1], reason: 'month $m');
    }
    // No Arabic left in any of the twelve.
    for (int m = 1; m <= 12; m++) {
      expect(RegExp(r'[\u0600-\u06FF]').hasMatch(hijriMonthName(m)), isFalse,
          reason: 'month $m still carries Arabic');
    }
  });

  test('the date line and the calendar read the same name', () async {
    const HijriDate d =
        HijriDate(year: 1448, month: 7, day: 23, anchored: true);
    final DateTime g = DateTime(2027, 1, 1);

    await Settings.instance.setLanguage('en');
    final String english = fmtHijriDate(d, g);
    expect(english, contains('Rajab'));
    expect(english, contains('AH'));
    expect(RegExp(r'[\u0600-\u06FF]').hasMatch(english), isFalse,
        reason: 'the English date line still carries Arabic: $english');
    // The calendar's own path: the same function the page calls.
    expect(hijriMonthName(d.month), 'Rajab');

    await Settings.instance.setLanguage('ar');
    final String arabic = fmtHijriDate(d, g);
    expect(arabic, contains('رجب'));
    expect(arabic, contains('هـ'));
    expect(hijriMonthName(d.month), 'رجب');
  });
}
