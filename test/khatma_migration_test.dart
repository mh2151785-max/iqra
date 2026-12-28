// A plan saved before the page range came from the printed mushaf is repaired
// once: the range becomes the whole mushaf, what he read stays read, and the
// daily portion he is used to stays what it was.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:iqra/data/khatma.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object> _legacyStore() => <String, Object>{
      'khatma': jsonEncode(<String, dynamic>{
        // A 30-day plan over a 439-page range, 40 pages already read.
        'plan': <String, dynamic>{
          'from': 1,
          'to': 439,
          'days': 30,
          'start': '2026-12-01T00:00:00.000',
          'completed': null,
        },
        'days': <dynamic>[
          <String, dynamic>{
            'date': '2026-12-01',
            'pages': List<int>.generate(20, (int i) => i + 1),
            'manual': 0,
          },
          <String, dynamic>{
            'date': '2026-12-02',
            'pages': List<int>.generate(20, (int i) => i + 21),
            'manual': 0,
          },
        ],
      }),
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(_legacyStore());
    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 25, 9);
    await k.init();
  });

  test('a legacy plan is widened to the printed mushaf', () async {
    final Khatma k = Khatma.instance;
    expect(k.plan!.totalPages, 439);
    expect(k.plan!.basis, '');

    final bool changed = await k.migrateToPrintedBasis(printedPages: 604);
    expect(changed, isTrue);
    expect(k.plan!.fromPage, 1);
    expect(k.plan!.toPage, 604);
    expect(k.plan!.totalPages, 604);
    expect(k.plan!.basis, KhatmaPlan.basisPrinted);
  });

  test('what he read stays read and the daily portion does not change', () async {
    final Khatma k = Khatma.instance;
    final int before = k.pagesRead;
    expect(before, 40);
    await k.migrateToPrintedBasis(printedPages: 604);
    expect(k.pagesRead, 40);
    // 439 over 30 days is 15 a day; 604 at the same pace is 41 days.
    expect(Khatma.perDayFor(439, 30), 15);
    expect(k.plan!.days, 41);
    expect(Khatma.perDayFor(k.plan!.totalPages, k.plan!.days), 15);
    // The finish date moved on its own, which is what a longer range means.
    expect(k.plan!.targetDate, DateTime(2026, 12, 1).add(const Duration(days: 40)));
  });

  test('the repair runs once and never touches a repaired plan again', () async {
    final Khatma k = Khatma.instance;
    expect(await k.migrateToPrintedBasis(printedPages: 604), isTrue);
    final KhatmaPlan repaired = k.plan!;
    expect(await k.migrateToPrintedBasis(printedPages: 604), isFalse);
    expect(await k.migrateToPrintedBasis(printedPages: 400), isFalse);
    expect(k.plan!.toPage, repaired.toPage);
    expect(k.plan!.days, repaired.days);
  });

  test('the repaired plan survives a fresh read of the store', () async {
    final Khatma k = Khatma.instance;
    await k.migrateToPrintedBasis(printedPages: 604);
    k.debugForgetInMemory();
    await k.init();
    expect(k.plan!.totalPages, 604);
    expect(k.plan!.basis, KhatmaPlan.basisPrinted);
    expect(k.pagesRead, 40);
    expect(await k.migrateToPrintedBasis(printedPages: 604), isFalse);
  });

  test('a new plan is born on the printed basis', () async {
    final Khatma k = Khatma.instance;
    await k.clear();
    await k.start(fromPage: 1, toPage: 604, days: 30);
    expect(k.plan!.basis, KhatmaPlan.basisPrinted);
    expect(await k.migrateToPrintedBasis(printedPages: 604), isFalse);
  });
}
