// Two cards in one row are one height.
//
// The owner circled the row under «متابعة القراءة»: the dhikr card carried a
// subtitle the tasbih card did not, and the shorter one sat centred with its
// edges at different heights. Measured from the widget tree, not from a
// picture.
//
// Run: flutter test test/home_row_heights_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/home_page.dart';
import 'package:iqra/ui/widgets.dart' show IqraCard;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'ar';
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 27, 17, 0);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 27, 17, 0));
    PrayerService.instance.compute();
    await loadSurahNames();
  });

  testWidgets('the dhikr card and the tasbih card are the same height',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const Scaffold(body: HomePage()),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));

    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      // ignore: avoid_print
      if ((t.data ?? '').length < 40) print('TEXT "${t.data}"');
    }
    final Finder dhikr = find.ancestor(
      of: find.text('أذكار المساء'),
      matching: find.byType(IqraCard),
    );
    final Finder tasbih = find.ancestor(
      of: find.text('المسبحة'),
      matching: find.byType(IqraCard),
    );
    expect(dhikr, findsOneWidget);
    expect(tasbih, findsOneWidget);

    final Rect a = tester.getRect(dhikr.first);
    final Rect b = tester.getRect(tasbih.first);
    // ignore: avoid_print
    print('MEASURED dhikr=$a tasbih=$b  dh=${a.height} tasbih_h=${b.height}');
    expect(a.height, b.height,
        reason: 'two cards in one row must share one height');
    expect(a.top, b.top, reason: 'and one top edge');
    expect(a.bottom, b.bottom, reason: 'and one bottom edge');
  });
}
