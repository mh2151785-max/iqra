// The app in English, screen by screen, and what is still Arabic in it.
//
// The owner asked for English on 26 December and again on 27 («ماهو من ضمن الي
// طلبتته»), so the language row ships. A coverage number counts call sites, not
// whether the English behind each one is real text rather than the Arabic
// falling through, so this harness does the other half: it renders each screen
// in English, writes a frame, and lists every string on it that is still Arabic
// - content excluded, because the mushaf and the adhkar are Arabic on purpose.
//
// Run: flutter test test/_english_frames.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/bookmarks.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/shell.dart';

import 'support/run_dir.dart';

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

final RegExp _arabic = RegExp(r'[\u0600-\u06FF]');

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
    PrayerService.clock = () => DateTime(2026, 12, 25, 7);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7));
    PrayerService.instance.compute();
    Khatma.instance.clock = () => DateTime(2026, 12, 25, 8);
    await Khatma.instance.init();
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await HomeAyahCache.instance.preload(DateTime(2026, 12, 25, 7));
    // The switch the whole harness exists to read.
    Settings.instance.language = 'en';
  });

  Future<void> settle(WidgetTester tester, [int ms = 900]) async {
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: ms)),
    );
    await tester.pump(const Duration(milliseconds: 60));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }

  /// Every string on screen, with what is still Arabic in it.
  void report(WidgetTester tester, String screen) {
    final List<String> arabic = <String>[];
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = t.data;
      if (d == null || d.trim().isEmpty) continue;
      if (!_arabic.hasMatch(d)) continue;
      arabic.add(d);
    }
    // ignore: avoid_print
    print('EN $screen arabicLeft=${arabic.length} '
        'sample=${arabic.take(10).map((String s) => s.length > 28 ? '${s.substring(0, 28)}…' : s).toList()}');
  }

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('en-$name.png')).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Future<GlobalKey> pumpShell(WidgetTester tester, int tab) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    RootShell.tab.value = tab;
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const RootShell(),
      ),
    ));
    await settle(tester, 1200);
    return key;
  }

  testWidgets('home in English', (WidgetTester tester) async {
    final GlobalKey key = await pumpShell(tester, 0);
    report(tester, 'home');
    await shoot(tester, key, 'home');
  });

  testWidgets('prayer in English', (WidgetTester tester) async {
    final GlobalKey key = await pumpShell(tester, 1);
    report(tester, 'prayer');
    await shoot(tester, key, 'prayer');
  });

  testWidgets('quran hub in English', (WidgetTester tester) async {
    final GlobalKey key = await pumpShell(tester, 2);
    report(tester, 'hub');
    await shoot(tester, key, 'hub');
  });

  testWidgets('reader in English', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ReaderPage(page: 589),
      ),
    ));
    await settle(tester, 1400);
    report(tester, 'reader-hidden');
    await shoot(tester, key, 'reader-hidden');
    // One tap raises the chrome, which is where the English labels are.
    await tester.tapAt(const Offset(195, 500));
    await tester.pumpAndSettle();
    await settle(tester, 400);
    report(tester, 'reader-chrome');
    await shoot(tester, key, 'reader-chrome');
  });

  testWidgets('more in English', (WidgetTester tester) async {
    final GlobalKey key = await pumpShell(tester, 4);
    report(tester, 'more');
    await shoot(tester, key, 'more');
  });
}
