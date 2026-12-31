import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/shell.dart';
import 'package:iqra/ui/home_page.dart';
import 'package:iqra/ui/quran_page.dart' show QuranPage;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> loadFont(String family, List<String> assets) async {
    final FontLoader l = FontLoader(family);
    for (final String a in assets) {
      l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
    }
    await l.load();
  }

  setUpAll(() async {
    sqfliteFfiInit();
    await loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List icons = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader mi = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer)));
    await mi.load();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await DailyHifz.instance.markShown(DateTime.now());
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async => null,
    );
  });

  testWidgets('the card catches up when the reader is closed', (
    WidgetTester tester,
  ) async {
    // He stopped at Luqman 27, page 413 - the card's own state in his report.
    await Settings.instance.setReadingPosition(413, 31, 27);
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
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.scrollUntilVisible(
      find.textContaining('توقفت عند الآية'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('٤١٣'), findsWidgets,
        reason: 'the card states the page he stopped on');

    await tester.tap(find.text('متابعة'));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ReaderPage), findsOneWidget,
        reason: 'the card opens the reader');

    // He reads on into At-Tawbah. The reader writes the place exactly as it
    // does on an arrival or a turn - the write is not what was broken.
    await Settings.instance.setReadingPosition(187, 9, 1);
    expect(Settings.instance.lastPage, 187);

    Navigator.of(tester.element(find.byType(ReaderPage))).pop();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    // The card is built from the same store the reader wrote to, so once it is
    // rebuilt it must name the new place. Before the fix it kept «٤١٣».
    expect(find.textContaining('١٨٧'), findsWidgets,
        reason: 'the card names the page he is on now, not the one he left');
    expect(find.textContaining('٤١٣'), findsNothing,
        reason: 'and it does not keep the page he left');
    // The surah's name on this line is read from the same Settings object in
    // the same build (home_page.dart:319 and :333), and both are written by one
    // call, so they cannot disagree; the name itself is not loaded by this
    // harness, which is why only the page is asserted here.
  });
}
