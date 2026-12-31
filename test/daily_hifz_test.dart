// The memorisation question: once a day, never twice, and never in the way.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames;
import 'package:iqra/ui/shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    await DailyHifz.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 26, 8);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 8));
    PrayerService.instance.compute();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async => null,
    );
  });

  Future<void> openApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const RootShell(),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('no hifz, no sheet: three launches in one day', (
    WidgetTester tester,
  ) async {
    await DailyHifz.instance.markShown(DateTime(2026, 12, 25));
    // Nothing is memorised and nothing is being learnt, so there is nothing to
    // ask about. The sheet used to fall back to yesterday's home ayah here and
    // appeared every day to someone who had never memorised anything - the
    // owner's words on the installed build: «بيظهر بطاقة آية الأمس برغم أنني
    // لم أعمل الحفظ».
    await openApp(tester);
    expect(find.textContaining('هل حفظت'), findsNothing,
        reason: 'no hifz means no question');

    // Dismissed, not answered: it does not come back today.
    await tester.tapAt(const Offset(195, 120));
    // Not pumpAndSettle: the prayer block breathes on a repeating controller
    // (b3e4d03), so the frame queue never empties and settle can only time out.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // Second and third launches.
    await openApp(tester);
    expect(find.textContaining('هل حفظت'), findsNothing,
        reason: 'the second launch of the day is silent');
    await openApp(tester);
    expect(find.textContaining('هل حفظت'), findsNothing,
        reason: 'and so is the third');
    // Let anything the shell started settle before the tree goes away: a query
    // still in flight holds sqflite's lock timer, and a timer outliving the
    // tree is a failure in its own right.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(seconds: 1));
  });

  test('the day is written down before the sheet is shown', () async {
    // Not today's date: the widget tests above launch the real app, which
    // records today as asked, and a fixed day that happens to BE today made
    // this test fail depending on the calendar. November is a day no other
    // test in this file touches.
    final DateTime day = DateTime(2026, 11, 3, 7);
    expect(DailyHifz.instance.shouldAsk(day), isTrue);
    await DailyHifz.instance.markShown(day);
    expect(DailyHifz.instance.shouldAsk(day), isFalse);
    expect(DailyHifz.instance.shouldAsk(DateTime(2026, 11, 4, 7)), isTrue);
  });

  test('the question is about a verse from the day before', () {
    final DateTime day = DateTime(2026, 12, 27, 7);
    final ref = DailyHifz.instance.yesterdayAyah(day);
    expect(ref.ayah, greaterThan(0));
    expect(ref.surah, greaterThan(0));
  });
}
