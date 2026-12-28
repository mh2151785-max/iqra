// The reading position the Quran tab's card continues from.
//
// The card reads `Settings.lastPage`, and on 27 December the owner found it
// frozen: «ديه دايما ثابته علي صفحه ٥٩٩ وده غلط». The cause was in the reader -
// the position was written from one branch of the frame load, under a condition
// that was false whenever the recitation was following, so a page the reader
// simply opened was never saved at all. This test holds the two ways of
// arriving at a page that a reader actually uses: opening the reader, and
// turning a page by hand.
//
// Run: flutter test test/reading_position_test.dart
import 'dart:io';
import 'dart:typed_data';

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
import 'package:iqra/ui/quran_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _loadFontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _loadFontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.instance.compute();
  });

  setUp(() {
    // Every case starts from the state the owner reported: a stale stored
    // position that the reader must overwrite, not preserve.
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lastPage': 599,
      'lastSurah': 98,
      'lastAyah': 1,
    });
  });

  Future<void> settle(WidgetTester tester, [int ms = 500]) async {
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: ms)),
    );
    await tester.pump(const Duration(milliseconds: 60));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }

  Future<void> openReader(WidgetTester tester, int page) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: ReaderPage(page: page),
    ));
    await settle(tester, 1400);
  }

  testWidgets('opening the reader saves the page it opened on',
      (WidgetTester tester) async {
    await Settings.instance.init();
    expect(Settings.instance.lastPage, 599, reason: 'the stale value is there');
    await openReader(tester, 100);
    await settle(tester, 400);
    // ignore: avoid_print
    print('POS after open: page=${Settings.instance.lastPage} '
        'surah=${Settings.instance.lastSurah} ayah=${Settings.instance.lastAyah}');
    expect(Settings.instance.lastPage, 100);
    expect(Settings.instance.lastSurah, isNotNull);
  });

  testWidgets('turning a page by hand moves the saved position',
      (WidgetTester tester) async {
    await Settings.instance.init();
    await openReader(tester, 100);
    await settle(tester, 400);
    expect(Settings.instance.lastPage, 100);

    // Right to left is forward in this mushaf: the next page comes from the
    // left edge, so the hand drags the page towards it.
    await tester.drag(find.byType(PageView), const Offset(-330, 0));
    await tester.pumpAndSettle();
    await settle(tester, 400);
    final int moved = Settings.instance.lastPage;
    // ignore: avoid_print
    print('POS after turn: page=$moved');
    expect(moved, isNot(100));
    expect(moved, inInclusiveRange(99, 102));
  });
}
