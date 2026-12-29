import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/bookmarks.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/home_page.dart' show HomePage, loadSurahNames;
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/more_page.dart' show DisplayPage, AlertsPage;
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;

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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 29, 7, 18);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 29, 7, 18));
    PrayerService.instance.compute();
    await Khatma.instance.init();
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await Settings.instance.setReadingPosition(129, 6, 9);
    await loadSurahNames();
    await DailyHifz.instance.markShown(DateTime(2026, 12, 29, 7, 18));
  });

  Future<void> shoot(WidgetTester tester, String name, Widget screen) async {
    tester.view.physicalSize = const Size(590, 1280);
    tester.view.devicePixelRatio = 590 / 390;
    tester.view.padding = FakeViewPadding.zero;
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: screen,
      ),
    ));
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 80));
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 1);
      final ByteData? d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/cmp/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(d!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('SHOT $name');
  }

  testWidgets('cmp shots', (WidgetTester tester) async {
    await shoot(tester, 'prayer', const Scaffold(body: PrayerPage()));
    await shoot(tester, 'alerts', const Scaffold(body: AlertsPage()));
    await shoot(tester, 'home', const Scaffold(body: HomePage()));
    await shoot(tester, 'reader', const Scaffold(body: ReaderPage(surah: 24)));
    await shoot(tester, 'reader_page', const Scaffold(body: ReaderPage(page: 354)));
    await shoot(tester, 'display', const Scaffold(body: DisplayPage()));
  });
}
