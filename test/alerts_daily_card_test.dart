// The prayer verse's controls on the alerts screen.
//
// The owner reshaped this section twice on 27 December: first the per-day cap
// went, then the four windows became the five prayers and one switch -
// «مفتاح واحد بس». This test holds the screen to the last shape: one switch,
// no windows, no numbers, and the verse follows the prayers.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart' show AlertsPage;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: AlertsPage(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    // The section sits below the prayer table and the adhan modes, so scroll
    // to it before reading it. Scrolling to the section rather than by a fixed
    // number of pixels: the page above it grew, and a pixel guess is a second
    // thing to keep true.
    await tester.scrollUntilVisible(
      find.text('آية الصلاة'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('the section is called آية الصلاة and has one switch',
      (WidgetTester tester) async {
    await open(tester);
    expect(find.textContaining('آية الصلاة'), findsWidgets);
    expect(find.textContaining('الرسالة القرآنية اليومية'), findsNothing);
    expect(find.textContaining('إظهار آية الصلاة في الإشعارات'), findsOneWidget);
    // The four window switches and the cap are gone.
    for (final String gone in <String>[
      'بعد الفجر',
      'النهار',
      'بعد المغرب',
      'قبل النوم',
      'أقصى عدد في اليوم',
    ]) {
      expect(find.textContaining(gone), findsNothing, reason: gone);
    }
  });

  testWidgets('the switch writes the setting it names',
      (WidgetTester tester) async {
    await open(tester);
    expect(Settings.instance.prayerAyahNotify, isFalse);
    // The switch on the same row as its own label, not the salawat one below.
    final Finder row = find
        .ancestor(
          of: find.text('إظهار آية الصلاة في الإشعارات'),
          matching: find.byType(Row),
        )
        .first;
    await tester.tap(find.descendant(of: row, matching: find.byType(Switch)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(Settings.instance.prayerAyahNotify, isTrue);
  });

  testWidgets('a stored cap from an earlier build is dropped',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{'daily_per_day': 2});
    await Settings.instance.init();
    await Settings.instance.dropDailyMessageCap();
    final SharedPreferences p = await SharedPreferences.getInstance();
    expect(p.containsKey('daily_per_day'), isFalse);
  });
}
