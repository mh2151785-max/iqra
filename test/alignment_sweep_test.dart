// Every screen on its own, at three widths, looking for the layout that only
// breaks on a phone that is not the one the frames were drawn on.
//
// The earlier attempt pumped RootShell and photographed the wrong page: all
// five tabs stay mounted, so an overflow inside a tab that was not on screen
// was reported against the screen that was. Each page is pumped directly here.
//
// A page that overflows throws "A RenderFlex overflowed by N pixels" during
// layout, which the tester hands back from takeException. The test names the
// page, the width and the pixels, so the report is a list of real failures
// rather than a claim that nothing is wrong.
import 'package:flutter/material.dart';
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
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/help_page.dart';
import 'package:iqra/ui/home_page.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/more_page.dart';
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/quran_page.dart' show QuranPage, ReaderPage, cacheSurahNames;

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import 'support/run_dir.dart';

Future<void> _font(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _fontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

/// The widths a phone actually arrives at: a small Android, the common
/// Android, and a large one. 390 is where the frames are drawn and the rest of
/// the suite already holds it.
const List<double> _widths = <double>[320, 360, 430];

/// The system text sizes worth holding: the app's own scale, the setting a man
/// with tired eyes picks first, and the largest Android offers. Large text
/// clipping is a fault he will find on his own phone, so it is checked here
/// rather than found there.
const List<double> _scales = <double>[1.0, 1.3, 2.0];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _fontFile('MaterialIcons',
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
    await DailyHifz.instance.markShown(DateTime(2026, 12, 25, 7));
  });

  Future<void> settle(WidgetTester tester, [int ms = 400]) async {
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: ms)),
    );
    await tester.pump(const Duration(milliseconds: 80));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    await tester.pump(const Duration(milliseconds: 80));
  }

  final Map<String, Widget Function()> pages = <String, Widget Function()>{
    'home': () => const HomePage(),
    'prayer': () => const PrayerPage(),
    'quran-hub': () => const QuranPage(),
    'reader': () => const ReaderPage(page: 589),
    'more': () => const MorePage(),
    'khatma': () => const KhatmaPage(),
    'help': () => const HelpPage(),
    'alerts': () => const AlertsPage(),
    'about': () => const AboutPage(),
  };

  for (final MapEntry<String, Widget Function()> page in pages.entries) {
    for (final double w in _widths) {
      for (final double scale in _scales) {
        final String tag = '${page.key} at ${w.toInt()} '
            '${scale == 1.0 ? 'normal text' : 'text x$scale'}';
        testWidgets(tag, (WidgetTester tester) async {
          tester.view.physicalSize = Size(w * 2, 844 * 2);
          tester.view.devicePixelRatio = 2.0;
          tester.view.padding =
              const FakeViewPadding(top: 24 * 2, bottom: 16 * 2);
          addTearDown(tester.view.reset);
          final GlobalKey key = GlobalKey();
          await tester.pumpWidget(RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: IqraTheme.light(tone: IqraPageTone.paper),
              builder: (BuildContext context, Widget? child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: Directionality(
                  textDirection: Tr.dir,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
              // These pages are tab bodies in the shell, so they expect the
              // shell's Scaffold above them: without one, the first InkWell
              // throws "No Material widget found" and the sweep reports the
              // harness instead of the page.
              home: Scaffold(body: page.value()),
            ),
          ));
          final List<FlutterErrorDetails> details = <FlutterErrorDetails>[];
          final void Function(FlutterErrorDetails)? previous = FlutterError.onError;
          FlutterError.onError = details.add;
          await settle(tester);
          FlutterError.onError = previous;
          if (details.isNotEmpty) {
            // ignore: avoid_print
            print('DETAIL $tag\n${details.first.toString().split('\n').take(28).join('\n')}');
          }
          final Object? error = tester.takeException();
          if (error == null) return;
          // A frame of the failure, so the report names what is on the screen
          // and not only what the exception said.
          final String path = runFile(
              'sweep-${page.key}-${w.toInt()}-x${scale.toStringAsFixed(1)}.png');
          await tester.runAsync(() async {
            final RenderRepaintBoundary b =
                key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            final ui.Image img = await b.toImage(pixelRatio: 2);
            final ByteData? png =
                await img.toByteData(format: ui.ImageByteFormat.png);
            File(path).writeAsBytesSync(png!.buffer.asUint8List());
          });
          fail('$tag: $error\nframe: $path');
        });
      }
    }
  }
}
