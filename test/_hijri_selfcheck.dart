// Internal self-consistency check of the Hijri conversion the app uses, over
// 1 August 2026 to 31 December 2027. Not a correctness check against Egypt's
// announcement: this only proves the tables round-trip and the month lengths
// agree with themselves. The diff against Dar al-Ifta is a separate job.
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

  test('round-trip and month lengths', () {
    final DateTime from = DateTime(2026, 8, 1);
    final DateTime to = DateTime(2027, 12, 31);
    final List<String> bad = <String>[];
    final List<String> differ = <String>[];
    final List<({String key, int days, DateTime first, bool truncated})> months =
        <({String key, int days, DateTime first, bool truncated})>[];
    int total = 0;
    DateTime d = from;
    String? lastKey;
    while (!d.isAfter(to)) {
      total++;
      final HijriCalendar h = HijriCalendar.fromDate(d);
      final DateTime back =
          HijriCalendar().hijriToGregorian(h.hYear, h.hMonth, h.hDay);
      if (back.year != d.year || back.month != d.month || back.day != d.day) {
        bad.add('${_iso(d)} -> ${h.hYear}-${h.hMonth}-${h.hDay} -> ${_iso(back)}');
      }
      final HijriDate svc = HijriService.instance.dateOf(d);
      if (svc.year != h.hYear || svc.month != h.hMonth || svc.day != h.hDay) {
        differ.add('${_iso(d)}: service ${svc.year}-${svc.month}-${svc.day} '
            'vs table ${h.hYear}-${h.hMonth}-${h.hDay}');
      }
      final String key = '${h.hYear}-${h.hMonth.toString().padLeft(2, '0')}';
      if (key != lastKey) {
        months.add((
          key: key,
          days: 1,
          first: d,
          truncated: d == from || d == to,
        ));
        lastKey = key;
      } else {
        final ({String key, int days, DateTime first, bool truncated}) last =
            months.removeLast();
        months.add((
          key: last.key,
          days: last.days + 1,
          first: last.first,
          truncated: last.truncated,
        ));
      }
      d = d.add(const Duration(days: 1));
    }

    // ignore: avoid_print
    print('SELFCHECK days=$total roundtrip_failures=${bad.length} '
        'service_vs_table_diffs=${differ.length}');
    for (final String b in bad.take(10)) {
      // ignore: avoid_print
      print('SELFCHECK BAD $b');
    }
    for (final String b in differ.take(10)) {
      // ignore: avoid_print
      print('SELFCHECK DIFF $b');
    }
    final List<String> lengths = <String>[];
    for (final ({String key, int days, DateTime first, bool truncated}) m
        in months) {
      lengths.add('${m.key}=${m.days}${m.truncated ? '*' : ''}');
    }
    // ignore: avoid_print
    print('SELFCHECK months ${lengths.join(' ')}');
    final Iterable<({String key, int days, DateTime first, bool truncated})> odd =
        months.where((({String key, int days, DateTime first, bool truncated}) m) =>
            !m.truncated && m.days != 29 && m.days != 30);
    // ignore: avoid_print
    print('SELFCHECK months_outside_29_30=${odd.length}');
  });
}

String _iso(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
