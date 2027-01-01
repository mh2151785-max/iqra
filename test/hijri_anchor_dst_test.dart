// The anchored Hijri date is a calendar date, not a duration.
//
// Egypt's clocks go forward on the last Thursday of April, so one local day in
// that week is 23 hours long. Measuring an offset in whole days on local time
// truncated that day away, and the header ran one day behind for the rest of
// the anchored month: 1 to 5 May 2027, and the same window every year.
//
// This test pins the exact window it was found in. It fails on duration
// arithmetic and passes on date arithmetic, which is the only proof worth
// having.
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/hijri_date.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  setUp(() => HijriService.instance.anchor = null);
  tearDown(() => HijriService.instance.anchor = null);

  /// Every day of the anchored Hijri month where the app disagrees with the
  /// table the app carries.
  List<String> disagreements(DateTime from) {
    final HijriCalendar start = HijriCalendar.fromDate(from);
    final List<String> wrong = <String>[];
    DateTime d = DateTime(from.year, from.month, from.day);
    while (true) {
      final HijriCalendar table = HijriCalendar.fromDate(d);
      if (table.hMonth != start.hMonth || table.hYear != start.hYear) break;
      final HijriDate app = HijriService.instance.dateOf(d);
      if (app.year != table.hYear ||
          app.month != table.hMonth ||
          app.day != table.hDay) {
        wrong.add('${_iso(d)} app=${app.year}-${app.month}-${app.day} '
            'table=${table.hYear}-${table.hMonth}-${table.hDay}');
      }
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return wrong;
  }

  test('the anchored month holds across the April change', () {
    // Dar al-Ifta naming 1 Jumada al-Ula 1448 on 8 April 2027, which is the
    // day the table says it is.
    HijriService.instance.anchor = HijriAnchor(
      hYear: 1448,
      hMonth: 11,
      hDay: 1,
      fetchedOn: DateTime(2027, 4, 8),
      fetchedAt: DateTime(2027, 4, 8, 6),
      source: kHijriSource,
    );
    final List<String> wrong = disagreements(DateTime(2027, 4, 8));
    expect(wrong, isEmpty,
        reason: 'the anchor may not shift the date: ${wrong.join('; ')}');
  });

  test('the anchored month holds across the October change', () {
    // 18 Jumada al-Ula 1448 announced on 29 October 2026: the clocks go back
    // that night, so the mirror case.
    HijriService.instance.anchor = HijriAnchor(
      hYear: 1448,
      hMonth: 5,
      hDay: 18,
      fetchedOn: DateTime(2026, 10, 29),
      fetchedAt: DateTime(2026, 10, 29, 6),
      source: kHijriSource,
    );
    final List<String> wrong = disagreements(DateTime(2026, 10, 26));
    expect(wrong, isEmpty,
        reason: 'the anchor may not shift the date: ${wrong.join('; ')}');
  });

  test('the anchor still vouches for its own day', () {
    HijriService.instance.anchor = HijriAnchor(
      hYear: 1448,
      hMonth: 11,
      hDay: 1,
      fetchedOn: DateTime(2027, 4, 8),
      fetchedAt: DateTime(2027, 4, 8, 6),
      source: kHijriSource,
    );
    final HijriDate d = HijriService.instance.dateOf(DateTime(2027, 4, 8));
    expect(d.anchored, isTrue);
    expect('${d.year}-${d.month}-${d.day}', '1448-11-1');
    // Day 30 of a month Egypt made 30 days is not covered by a day-1 anchor.
    final HijriDate late = HijriService.instance.dateOf(DateTime(2027, 5, 7));
    expect(late.anchored, isFalse);
  });
}

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
