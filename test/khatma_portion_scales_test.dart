// The plan's length has to reach the day's portion.
//
// He made four plans - 30, 60, 90 and 180 days - and the screen showed him the
// same line on all four. The line he was reading was the juz boundary («الجزء
// ١ — من الفاتحة ١ إلى البقرة ١٤١»), which is the same on day one of every plan
// because every plan starts at page one, and the card led with it instead of
// with the portion. This test holds the arithmetic that line was hiding: four
// plans, four different first days, and every page of the mushaf read once.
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

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await MushafLayout.instance.load();
  });

  /// One plan, read exactly as asked every day, and what the screen says.
  Future<({int day1From, int day1To, int lastFrom, int lastTo, int read})>
      run(int days) async {
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2027, 1, 1, 8);
    await k.init();
    await k.clear();
    await k.start(fromPage: 1, toPage: 604, days: days);
    int day1From = 0;
    int day1To = 0;
    int lastFrom = 0;
    int lastTo = 0;
    for (int i = 1; i <= days; i++) {
      k.clock = () => DateTime(2027, 1, i, 8);
      final int from = k.nextPage;
      final int need = k.todayRemaining;
      final int to = need == 0 ? from - 1 : (from + need - 1).clamp(from, 604);
      if (i == 1) {
        day1From = from;
        day1To = to;
      }
      if (i == days) {
        lastFrom = from;
        lastTo = to;
      }
      for (int p = from; p <= to; p++) {
        await k.recordPage(p);
      }
    }
    return (
      day1From: day1From,
      day1To: day1To,
      lastFrom: lastFrom,
      lastTo: lastTo,
      read: k.pagesRead,
    );
  }

  test('four plans, four different first days', () async {
    final r30 = await run(30);
    final r60 = await run(60);
    final r90 = await run(90);
    final r180 = await run(180);

    // About twenty pages a day over thirty days, and three or four over a
    // hundred and eighty: the portion has to follow the length of the plan.
    expect(r30.day1To, inInclusiveRange(18, 24));
    expect(r60.day1To, inInclusiveRange(9, 13));
    expect(r90.day1To, inInclusiveRange(6, 9));
    expect(r180.day1To, inInclusiveRange(3, 6));

    final Set<int> ends = <int>{
      r30.day1To,
      r60.day1To,
      r90.day1To,
      r180.day1To,
    };
    expect(ends.length, 4, reason: 'the four plans cannot share one first day');

    // Day one of a 180-day plan is nowhere near the middle of al-Baqarah.
    expect(r180.day1To, lessThan(6));
  });

  test('every plan covers page 1 to 604 exactly once, and ends on 604',
      () async {
    for (final int days in <int>[30, 60, 90, 180]) {
      final r = await run(days);
      expect(r.day1From, 1, reason: 'a $days-day plan starts at page one');
      expect(r.read, 604, reason: 'a $days-day plan reads the whole mushaf');
      expect(r.lastTo, 604,
          reason: 'the last day of a $days-day plan ends on the last page');
      expect(r.lastFrom, lessThanOrEqualTo(r.lastTo));
    }
  });

  test('the label describes only the range it is given', () async {
    String d(int n) => Settings.instance.n(n);
    // Day one of a thirty-day plan ends inside al-Baqarah, not at its end.
    expect(khatmaPortionInWords(1, 21, d), isNot(contains('كاملة')));
    expect(khatmaPortionInWords(1, 21, d), contains('١٤١'));
    // A whole surah is still called whole, when it really is whole.
    expect(khatmaPortionInWords(1, 1, d), 'سورة الفاتحة كاملة');
    expect(khatmaPortionInWords(2, 49, d), 'سورة البقرة كاملة');
    // And a range that stops at 2:141 is not the whole of al-Baqarah.
    expect(khatmaPortionInWords(3, 21, d), isNot(contains('كاملة')));
  });

  test('a day marked done from the home card moves him on by the portion',
      () async {
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2027, 1, 1, 8);
    await k.init();
    await k.clear();
    await k.start(fromPage: 1, toPage: 604, days: 180);
    expect(k.todayRemaining, 4);
    final int before = k.nextPage;
    await k.markToday();
    expect(k.pagesRead, 4, reason: '«تمّ» counts the day the plan asked for');
    expect(k.nextPage, before + 4,
        reason: 'a day counted by hand still carries him forward');
  });
}
