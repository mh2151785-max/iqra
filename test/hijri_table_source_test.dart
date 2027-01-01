// One source of truth for every Hijri date the app draws.
//
// The header, the calendar cells and the holiday marks all read
// HijriService.dateOf. These tests prove that function answers from one place:
// the bundled Egyptian table when it covers the day, the stored announcement
// inside the month it vouches for, and Umm al-Qura only outside both.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/format.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/hijri_date.dart';
import 'package:iqra/data/hijri_table.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await HijriTable.instance.init();
  });

  setUp(() => HijriService.instance.anchor = null);
  tearDown(() => HijriService.instance.anchor = null);

  test('the bundled table is what the app answers from, day by day', () {
    expect(HijriTable.instance.loaded, isTrue);
    expect(HijriTable.instance.days, 518);
    final List<String> wrong = <String>[];
    DateTime d = DateTime(2026, 8, 1);
    while (!d.isAfter(DateTime(2027, 12, 31))) {
      final HijriTableEntry? row = HijriTable.instance.forDay(d);
      final HijriDate got = HijriService.instance.dateOf(d);
      if (row == null ||
          got.year != row.year ||
          got.month != row.month ||
          got.day != row.day ||
          got.status != row.status) {
        wrong.add('${HijriTable.key(d)}: table '
            '${row?.year}-${row?.month}-${row?.day} app '
            '${got.year}-${got.month}-${got.day}');
      }
      d = DateTime(d.year, d.month, d.day + 1);
    }
    expect(wrong, isEmpty, reason: wrong.take(5).join('; '));
  });

  test('the header line and the calendar cell are the same date', () {
    // The header prints fmtHijriDate(dateOf(day)); the calendar draws
    // dateOf(day).day. If they ever read different sources this fails.
    final List<String> wrong = <String>[];
    DateTime d = DateTime(2027, 5, 1);
    while (d.month == 5) {
      final HijriDate h = HijriService.instance.dateOf(d);
      final String header = fmtHijriDate(h, d);
      if (!header.contains(ar('${h.day}'))) {
        wrong.add('${HijriTable.key(d)} header="$header" cell=${h.day}');
      }
      d = DateTime(d.year, d.month, d.day + 1);
    }
    expect(wrong, isEmpty, reason: wrong.join('; '));
  });

  test('an announcement wins for its whole month, both directions', () {
    // Egypt's statement of 12 September 2026: that day is 30 Rabi al-Awwal, so
    // 1 Rabi al-Thani is Sunday 13 September and the month began 14 August.
    HijriService.instance.anchor = HijriAnchor(
      hYear: 1448,
      hMonth: 3,
      hDay: 30,
      fetchedOn: DateTime(2026, 9, 12),
      fetchedAt: DateTime(2026, 9, 12, 6),
      source: kHijriSource,
    );
    final HijriDate start = HijriService.instance.dateOf(DateTime(2026, 8, 14));
    final HijriDate before = HijriService.instance.dateOf(DateTime(2026, 8, 13));
    final HijriDate end = HijriService.instance.dateOf(DateTime(2026, 9, 12));
    final HijriDate after = HijriService.instance.dateOf(DateTime(2026, 9, 13));
    expect('${start.year}-${start.month}-${start.day}', '1448-3-1');
    expect(start.anchored, isTrue);
    expect('${end.year}-${end.month}-${end.day}', '1448-3-30');
    expect('${after.year}-${after.month}-${after.day}', '1448-4-1');
    // Backwards as well: the day before the announced month start belongs to
    // the previous month, not to a table that disagrees.
    expect(before.anchored, isFalse);
    expect('${before.year}-${before.month}-${before.day}', '1448-2-30');
  });

  test('the bundled table agrees with Egypt where Umm al-Qura did not', () {
    // This is why the table was bundled: on 12 September 2026 Dar al-Ifta said
    // 30 Rabi al-Awwal and the Umm al-Qura table said 1 Rabi al-Thani. The
    // bundled Egyptian row says 30 Rabi al-Awwal, so the app no longer needs an
    // announcement to be right about that day.
    final HijriTableEntry row =
        HijriTable.instance.forDay(DateTime(2026, 9, 12))!;
    expect('${row.year}-${row.month}-${row.day}', '1448-3-30');
    expect(row.status, HijriStatus.announced);
    final HijriDate app = HijriService.instance.dateOf(DateTime(2026, 9, 12));
    expect('${app.year}-${app.month}-${app.day}', '1448-3-30');
    expect(app.status, HijriStatus.announced);
  });

  test('a contradiction between announcement and table is detected', () {
    // A month the table carries only as a projection: an announcement that
    // lands a day off it must be visible, not silently swallowed.
    final DateTime day = DateTime(2027, 12, 1);
    final HijriTableEntry row = HijriTable.instance.forDay(day)!;
    expect(row.status, HijriStatus.projection);
    final HijriDate announced = HijriDate(
        year: row.year, month: row.month, day: row.day + 1, anchored: true);
    expect(HijriService.contradicts(announced, row), isTrue);
    expect(
        HijriService.contradicts(
            HijriDate(year: row.year, month: row.month, day: row.day, anchored: true),
            row),
        isFalse);
  });

  test('outside the bundled range the app falls back to Umm al-Qura', () {
    final HijriDate far = HijriService.instance.dateOf(DateTime(2029, 3, 1));
    expect(far.status, HijriStatus.table);
    expect(HijriTable.instance.forDay(DateTime(2029, 3, 1)), isNull);
  });
}
