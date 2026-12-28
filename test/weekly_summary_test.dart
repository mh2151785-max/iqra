// The weekly summary: a week of data or nothing at all, and the numbers it
// prints are the log's own.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/reading_log.dart';
import 'package:iqra/ui/weekly_summary_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final DateTime now = DateTime(2026, 12, 26, 12);

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    ReadingLog.instance.clearForTest();
  });

  // The log is a singleton, and another file's golden of the home screen must
  // not see this file's week.
  tearDown(() => ReadingLog.instance.clearForTest());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: WeeklySummaryCard(now: now)),
      ),
    ));
    await tester.pump();
  }

  testWidgets('nothing at all before a week of data', (
    WidgetTester tester,
  ) async {
    await ReadingLog.instance.record(1, at: now.subtract(const Duration(days: 1)));
    await ReadingLog.instance.record(2, at: now);
    await pump(tester);
    expect(find.textContaining('هذا الأسبوع'), findsNothing,
        reason: 'two days is not a week, and a week of zeros is worse than no card');
  });

  testWidgets('the week it prints is the week in the log', (
    WidgetTester tester,
  ) async {
    // Seven days: 3 pages, 2, 0, 4, 1, 0, 2 = 12 pages on 5 days.
    const List<int> perDay = <int>[3, 2, 0, 4, 1, 0, 2];
    for (int i = 0; i < 7; i++) {
      final DateTime day = now.subtract(Duration(days: 6 - i));
      for (int p = 1; p <= perDay[i]; p++) {
        await ReadingLog.instance.record(p, at: day);
      }
    }
    expect(ReadingLog.instance.hasWeek(now), isTrue);
    await pump(tester);
    expect(find.textContaining('هذا الأسبوع'), findsOneWidget);
    expect(find.textContaining('١٢'), findsOneWidget,
        reason: 'twelve pages');
    expect(find.textContaining('٥'), findsWidgets,
        reason: 'on five of the seven days');
  });

  test('a page counted once a day, however often it is turned', () async {
    final DateTime day = DateTime(2026, 12, 20, 9);
    await ReadingLog.instance.record(7, at: day);
    await ReadingLog.instance.record(7, at: day.add(const Duration(minutes: 5)));
    final int pages = ReadingLog.instance
        .week(day)
        .fold<int>(0, (int a, ({String day, int pages}) d) => a + d.pages);
    expect(pages, 1);
  });
}
