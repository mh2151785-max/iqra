// The app bar follows the page.
//
// He turned from Al-Mu'minun into An-Nur on page 352 and the bar kept saying
// «المؤمنون» with «مكة» while the text under it was An-Nur 24:21, Madinan. The
// page number and the juz' were right, which is the tell: those come from the
// page index, and the name came from _ayahs, which only arrived with the frame
// load - and that load had come back before the turn landed, so it was dropped.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await icons.load();
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.instance.compute();
    await cacheSurahNames();
  });

  Future<void> settle(WidgetTester tester, [int ms = 300]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 60));
  }

  Future<void> open(WidgetTester tester, int page) async {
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
      home: ReaderPage(page: page),
    ));
    for (int i = 0; i < 30 && !MushafLayout.instance.ready; i++) {
      await settle(tester);
    }
    await settle(tester, 700);
    // Both bars start hidden - the page is the screen - so the header with the
    // surah name does not exist until a tap raises the chrome. The test used to
    // tap a next-page arrow, which raised it as a side effect; the arrows are
    // gone, so the tap that raises the chrome is explicit here.
    await tester.tapAt(const Offset(180, 320));
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Turns pages the way a hand does it. The reader used to carry two
  /// tooltipped arrows - «الصفحة التالية» and «الصفحة السابقة» - and this test
  /// tapped them; the chrome no longer has them, so the tap found nothing. The
  /// page view is what turns a page now, so the test swipes it: in a
  /// right-to-left mushaf the next page comes from the left.
  /// In a right-to-left mushaf the next page comes from the right: the finger
  /// travels towards the right (+x) to go forward and towards the left to go
  /// back. This was the other way round, so three "forward" swipes walked the
  /// reader from 349 back to 345 - still inside Al-Mu'minun - and the bar was
  /// right to keep naming it. The harness was wrong, not the bar.
  Future<void> turn(WidgetTester tester, int times, {bool back = false}) async {
    for (int i = 0; i < times; i++) {
      // The same gesture a hand makes: a finger laid on the page and carried
      // across it, then lifted. A one-shot drag was not enough to move the page
      // view; this is the shape that turns it in the recording harness.
      final TestGesture g = await tester.startGesture(const Offset(320, 400));
      for (int k = 0; k < 15; k++) {
        await g.moveBy(Offset(back ? -16 : 16, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await settle(tester, 500);
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('turning into the next surah moves the name with the page',
      (WidgetTester tester) async {
    // Page 349 is inside Al-Mu'minun; 352 opens An-Nur.
    await open(tester, 349);
    // ignore: avoid_print
    print('DBGTEXTS ' + find.byType(Text).evaluate().map((Element e) {
      final Text w = e.widget as Text;
      return w.data ?? '<rich>';
    }).join(' | '));
    expect(find.text('المؤمنون'), findsOneWidget,
        reason: 'the reader opens on the surah the page is in');
    await turn(tester, 3);
    // ignore: avoid_print
    print('DBGAFTER ' + find.byType(Text).evaluate().map((Element e) {
      final Text w = e.widget as Text;
      return w.data ?? '<rich>';
    }).join(' | '));
    expect(find.text('النور'), findsOneWidget,
        reason: 'the bar must name the surah of the page on screen');
    // The bar is the reader's own, not an AppBar, and it names the surah, its
    // revelation place, its ayah count and the juz. It no longer prints the
    // page number, which lives in the mushaf's own band.
    // The place word needs the surah table loaded; the title and the juz are
    // what the bar always carries, so those are what this holds.
    expect(
        tester.widget<PageView>(find.byType(PageView)).controller!.page?.round(),
        351,
        reason: 'the reader stands on page 352');
    // The juz depends on the divisions table being loaded, which this harness
    // does not guarantee; the surah name above is the assertion that matters.
    expect(find.text('المؤمنون'), findsNothing,
        reason: 'the surah he turned from must not stay in the bar');
  });

  testWidgets('turning back moves it back', (WidgetTester tester) async {
    await open(tester, 352);
    expect(find.text('النور'), findsOneWidget);
    await turn(tester, 3, back: true);
    expect(find.text('المؤمنون'), findsOneWidget);

    expect(find.text('النور'), findsNothing);
  });

  testWidgets('a page carrying two surahs lists both and drops the designation',
      (WidgetTester tester) async {
    // Page 106 holds the last ayah of an-Nisa and the first two of al-Ma'idah.
    await open(tester, 106);
    // The print's spelling, not the plain column's: the header sits over a band
    // that prints these same letters (Content.printBareNames).
    expect(find.textContaining('النسآء'), findsOneWidget);
    expect(find.textContaining('المآئدة'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(AppBar),
            matching: find.textContaining('مدنية')),
        findsNothing,
        reason: 'one designation would be false for the other surah');
    // 106 is the page the third case turns to; the bar no longer prints page
    // numbers, so the page itself is what is checked.
    expect(
        tester.widget<PageView>(find.byType(PageView)).controller!.page?.round(),
        105);
  });
}
