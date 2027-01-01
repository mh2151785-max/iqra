// The day after a 30-day anchored month is the first of the next month.
//
// Dar al-Ifta reported the crescent not sighted on 12 September 2026, so that
// day was 30 Rabi al-Awwal and 1 Rabi al-Thani was Sunday 13 September. The
// anchor stored from that announcement covered days 1 to 30 of Rabi al-Awwal
// and then handed the next day back to the Umm al-Qura table, which believes
// the month ended on day 29: the app drew 13 September as 2 Rabi al-Thani and
// skipped 1 Rabi al-Thani entirely.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/hijri_date.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  setUp(() {
    // Egypt's statement of 12 September 2026: 30 Rabi al-Awwal.
    HijriService.instance.anchor = HijriAnchor(
      hYear: 1448,
      hMonth: 3,
      hDay: 30,
      fetchedOn: DateTime(2026, 9, 12),
      fetchedAt: DateTime(2026, 9, 12, 6),
      source: kHijriSource,
    );
  });
  tearDown(() => HijriService.instance.anchor = null);

  test('the announced day 30 is drawn as announced', () {
    final HijriDate d = HijriService.instance.dateOf(DateTime(2026, 9, 12));
    expect('${d.year}-${d.month}-${d.day}', '1448-3-30');
  });

  test('the day after a 30-day month is the first of the next month', () {
    final HijriDate d = HijriService.instance.dateOf(DateTime(2026, 9, 13));
    expect('${d.year}-${d.month}-${d.day}', '1448-4-1',
        reason: 'Egypt observed 1 Rabi al-Thani on Sunday 13 September');
  });

  test('and the month keeps counting forward from there', () {
    final HijriDate d = HijriService.instance.dateOf(DateTime(2026, 9, 20));
    expect('${d.year}-${d.month}-${d.day}', '1448-4-8');
  });

  test('a 29-day announcement still hands back to the table', () {
    // An anchor that names day 1 does not say whether the month is 29 or 30
    // days long, so the table still decides the end of that month.
    HijriService.instance.anchor = HijriAnchor(
      hYear: 1448,
      hMonth: 11,
      hDay: 1,
      fetchedOn: DateTime(2027, 4, 8),
      fetchedAt: DateTime(2027, 4, 8, 6),
      source: kHijriSource,
    );
    final HijriDate d = HijriService.instance.dateOf(DateTime(2027, 5, 7));
    expect(d.anchored, isFalse);
  });
}
