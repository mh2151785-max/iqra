// Khatma across a date change, in one process and one store.
//
// This was two files sharing a prefs file in the sandbox. The read half seeded
// itself when its writer had not run, but it then called init() while the model
// was already loaded - so its "the plan survived" assertions could pass without
// anything having been read from disk at all. One test now, one isolated store,
// and the in-memory state dropped before the second read.
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/data/khatma.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a 10-day plan started on 25 Dec is the same plan on 28 Dec, caught up',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 25, 8, 30);
    await k.init();
    expect(k.hasPlan, isFalse, reason: 'the store starts empty');

    await k.start(fromPage: 1, toPage: 439, days: 10);
    for (int p = 1; p <= 40; p++) {
      await k.recordPage(p);
    }
    expect(k.pagesRead, 40);
    expect(k.todayRequired, 44);

    // A fresh launch three days later: the same store, nothing in memory.
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 28, 8, 30);
    await k.init();

    expect(k.hasPlan, isTrue, reason: 'the plan must survive the process boundary');
    expect(k.plan!.totalPages, 439);
    expect(k.plan!.days, 10);
    expect(k.plan!.startDate, DateTime(2026, 12, 25));
    expect(k.pagesRead, 40, reason: 'the 40 pages read on the 25th are still read');

    expect(k.dayNumber, 4);
    expect(k.missedDays, 2);
    expect(k.daysLeft, 7);
    expect(k.remainingPages, 399);
    expect(k.todayRequired, 57, reason: 'catch-up over the days left, not drift');
    expect(k.todayDelta, -57);
    expect(k.todayRemaining, 57);

    await k.markToday();
    expect(k.todayDone, isTrue);
    expect(k.pagesRead, 97);
    expect(k.remainingPages, 342);
  });
}
