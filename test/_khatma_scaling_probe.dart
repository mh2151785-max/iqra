// A probe: what each plan length actually asks for, day by day.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/mushaf_pagination.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('what each plan asks for', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await MushafLayout.instance.load();
    final String Function(int) d = Settings.instance.n;

    for (final int days in <int>[30, 60, 90, 180]) {
      final Khatma k = Khatma.instance;
      k.debugForgetInMemory();
      final DateTime day1 = DateTime(2027, 1, 1, 8);
      k.clock = () => day1;
      await k.init();
      await k.clear();
      await k.start(fromPage: 1, toPage: 604, days: days);

      final List<String> rows = <String>[];
      int page = 1;
      for (int i = 1; i <= days; i++) {
        final DateTime now = DateTime(2027, 1, i, 8);
        k.clock = () => now;
        final int from = k.nextPage;
        final int need = k.todayRemaining;
        final int to = need == 0 ? from - 1 : (from + need - 1).clamp(from, 604);
        if (i <= 2 || i == days) {
          final List<Ayah> endPage = MushafLayout.instance.ayahsOfPage(to);
          final Ayah end = endPage.isEmpty ? MushafLayout.instance.ayahsOfPage(604).last : endPage.last;
          rows.add('day $i: pages $from..$to  ends ${end.surah}:${end.ayah}  '
              'need=$need  words=${khatmaPortionInWords(from, to, d)}');
        }
        // Read exactly what was asked.
        for (int p = from; p <= to; p++) {
          await k.recordPage(p);
          page = p + 1;
        }
      }
      // ignore: avoid_print
      print('PLAN $days  pagesRead=${k.pagesRead}  remaining=${k.remainingPages}  lastPage=$page');
      for (final String r in rows) {
        // ignore: avoid_print
        print('PLAN $days  $r');
      }
    }
  });
}
