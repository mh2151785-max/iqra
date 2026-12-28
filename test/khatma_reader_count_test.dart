// Turning pages in the reader counts toward the khatma.
//
// The reader records the page the hand turned, so a man who reads in the mushaf
// never has to remember to log it. Three turns are three pages.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

Future<void> _ff(String fam, String path) async {
  final Uint8List b = File(path).readAsBytesSync();
  final FontLoader l = FontLoader(fam)
    ..addFont(Future<ByteData>.value(ByteData.view(b.buffer)));
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _f('UthmanicHafs', <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _ff('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 25, 7);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7));
    PrayerService.instance.compute();
  });

  testWidgets('three hand turns are three pages', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final Khatma k = Khatma.instance;
    k.debugForgetInMemory();
    k.clock = () => DateTime(2026, 12, 25, 9);
    await k.init();
    await k.clear();
    await k.start(fromPage: 1, toPage: 604, days: 30);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      builder: (BuildContext c, Widget? child) => Directionality(
        textDirection: Tr.dir,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const ReaderPage(page: 5),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(MushafLayout.instance.ready, isTrue);
    expect(k.pagesRead, 0, reason: 'opening a page is not reading it');

    for (int i = 0; i < 3; i++) {
      await tester.fling(
          find.byType(PageView).first, const Offset(-320, 0), 1500);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 300));
    }
    // ignore: avoid_print
    print('DBG pagesRead=${k.pagesRead}');
    expect(k.pagesRead, 3, reason: 'three turns are three pages');
  });
}
