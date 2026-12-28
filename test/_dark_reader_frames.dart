// The reader's top bar in dark mode, shot on the real screen.
//
// The owner's report: with the phone in dark mode and the page on paper, the
// bar over the mushaf stayed very light and could not be read. The bar rides on
// the page, so its ink must come from the page tone, not from the app theme.
//
// Run: flutter test test/_dark_reader_frames.dart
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
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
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
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await DailyHifz.instance.markShown(DateTime(2026, 12, 25, 7));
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

  Future<GlobalKey> pump(
    WidgetTester tester,
    Widget home, {
    required ThemeData theme,
  }) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    Settings.instance.language = 'ar';
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: home,
      ),
    ));
    await settle(tester, 1400);
    return key;
  }

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('$name.png')).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  /// One tap in the middle of the page raises the two bars.
  Future<void> raiseBars(WidgetTester tester) async {
    await tester.tapAt(const Offset(195, 430));
    await settle(tester, 400);
  }

  /// The bar's own numbers, read off the render tree: the title's ink against
  /// the paper it is printed on.
  void barNumbers(WidgetTester tester, String screen) {
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = t.data;
      if (d == null || d.isEmpty) continue;
      if (d.contains('صفحة') || d.contains('الجزء') || d.contains('المطففين')) {
        final Color? c = t.style?.color;
        // ignore: avoid_print
        print('BAR $screen "$d" ink=${c == null ? 'theme' : '#${c.toARGB32().toRadixString(16)}'}');
      }
    }
  }

  testWidgets('dark phone, paper page: the bar is readable',
      (WidgetTester tester) async {
    Settings.instance.pageTone = 'paper';
    final GlobalKey key = await pump(
      tester,
      const ReaderPage(page: 588),
      theme: IqraTheme.dark(tone: IqraPageTone.paper),
    );
    await raiseBars(tester);
    barNumbers(tester, 'dark+paper');
    await shoot(tester, key, 'reader-dark-paper-bar');
  });

  testWidgets('dark phone, night page: the bar is readable',
      (WidgetTester tester) async {
    Settings.instance.pageTone = 'night';
    final GlobalKey key = await pump(
      tester,
      const ReaderPage(page: 588),
      theme: IqraTheme.dark(tone: IqraPageTone.night),
    );
    await raiseBars(tester);
    barNumbers(tester, 'dark+night');
    await shoot(tester, key, 'reader-dark-night-bar');
  });

  testWidgets('light phone, paper page: the bar is unchanged',
      (WidgetTester tester) async {
    Settings.instance.pageTone = 'paper';
    final GlobalKey key = await pump(
      tester,
      const ReaderPage(page: 588),
      theme: IqraTheme.light(tone: IqraPageTone.paper),
    );
    await raiseBars(tester);
    barNumbers(tester, 'light+paper');
    await shoot(tester, key, 'reader-light-paper-bar');
  });
}
