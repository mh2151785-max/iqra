// Raw material for the promo video: five real screens at 1080 x 2340.
//
// 1080 x 2340 is a 360 x 780 dp screen at 3x, so the shots are the app's own
// layout at that size, not a scaled-up phone frame. No debug banner, nothing
// drawn by the harness: every pixel is the app.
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
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/shell.dart';

const String _out = '/downloads/promo';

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
    if (HijriCalendar.supportedLocales.contains('ar')) HijriCalendar.setLocal('ar');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'ar';
    await Content.instance.init();
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    await HomeAyahCache.instance.preload(DateTime(2026, 12, 25, 7));
    PrayerService.clock = () => DateTime(2026, 12, 25, 7);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7));
    PrayerService.instance.compute();
    Khatma.instance.clock = () => DateTime(2026, 12, 25, 8);
    await Khatma.instance.init();
    // The day's memorisation question is asked at the first launch of the day
    // and draws a sheet over whatever screen is up. These shots are of the
    // screens, so the question is marked shown for today first.
    await DailyHifz.instance.init();
    await DailyHifz.instance.markShown(DateTime.now());
    Directory(_out).createSync(recursive: true);
  });

  Future<void> setup(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 16 * 3);
    addTearDown(tester.view.reset);
  }

  // The boundary wraps the MaterialApp, not the home screen inside it: a
  // pushed route (the reader) sits beside the home in the Navigator, so a
  // boundary inside the app photographs the screen underneath the route.
  Widget wrap(Widget home, GlobalKey key) => RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: home,
        ),
      );

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 3);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT $name ${img.width}x${img.height}');
    });
  }

  for (final (String name, int tab) in <(String, int)>[
    ('01-home', 0),
    ('03-prayer', 1),
    ('04-adhkar', 3),
  ]) {
    testWidgets('shot $name', (WidgetTester tester) async {
      await setup(tester);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(wrap(const RootShell(), key));
      await tester.pump(const Duration(milliseconds: 300));
      RootShell.tab.value = tab;
      // The adhkar categories load their item counts from the content
      // database; short of that they draw «…» under every title, which is the
      // loading state and not a screen to put in a promo.
      // Two rounds: the cards' FutureBuilders start their queries on the
      // first real-async window and rebuild on the pump after it, so a single
      // window photographs them still saying «…».
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1200)));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 1200)));
      await tester.pump(const Duration(milliseconds: 400));
      await shoot(tester, key, name);
      PrayerService.instance.disposeTicker();
      await tester.pumpWidget(const SizedBox.shrink());
      // The shell arms a ten-second timer on mount; a test that ends with it
      // pending fails on the invariant, and the shot would be taken with it
      // still armed either way. Drain it.
      await tester.pump(const Duration(seconds: 12));
    });
  }

  testWidgets('shot 02-reader-604', (WidgetTester tester) async {
    await setup(tester);
    // The reader needs the mushaf's page box before it can open at a page: on
    // a device that box comes from having read once, so the harness does that
    // first. Without it openReader returns and the shot is the hub.
    await tester.pumpWidget(wrap(const ReaderPage(page: 1), GlobalKey()));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(MushafLayout.instance.count, greaterThan(0));
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(wrap(const RootShell(), key));
    await tester.pump(const Duration(milliseconds: 300));
    RootShell.tab.value = 2;
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pump(const Duration(milliseconds: 300));
    openReader(tester.element(find.byType(RootShell)), page: 604);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await tester.pump(const Duration(milliseconds: 500));
    // The page bar is part of the reader; the shot is the page as he sees it,
    // so the bar is left where it is rather than toggled off.
    await shoot(tester, key, '02-reader-604');
    PrayerService.instance.disposeTicker();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('shot 05-khatma', (WidgetTester tester) async {
    await setup(tester);
    // A real plan with real numbers, so the card is not the setup form.
    await tester.pumpWidget(wrap(const ReaderPage(page: 1), GlobalKey()));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 200));
    final Khatma k = Khatma.instance;
    k.clock = () => DateTime(2026, 12, 25, 8);
    await k.clear();
    await k.start(fromPage: 1, toPage: 439, days: 30);
    for (int p = 1; p <= 40; p++) {
      await k.recordPage(p);
    }
    k.clock = () => DateTime(2026, 12, 27, 8);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(wrap(const KhatmaPage(), key));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pump(const Duration(milliseconds: 300));
    await shoot(tester, key, '05-khatma');
  });
}
