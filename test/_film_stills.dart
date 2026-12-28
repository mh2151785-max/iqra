// Four clean stills for the film: prayer times, qibla, khatma, reciters.
//
// Every frame is drawn by the app itself at 1080x1920 (360x640 dp at 3x) with
// no status bar, no harness overlay and no invented values: the prayer times
// come from the real calculation for Cairo on the pinned day, the qibla dial
// gets a real heading through the same channel the platform uses, and the
// khatma is a plan started exactly the way the button starts one.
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
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/adhkar_page.dart';
import 'package:iqra/ui/home_page.dart';
import 'package:iqra/ui/khatma_page.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage;
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/quran_page.dart' show RecitersPage, cacheSurahNames;

const String _out = '/tmp/film';
// The film needs every still twice, in the light theme and in the dark one.
// --dart-define=DARK=true renders the same screens through IqraTheme.dark and
// writes them with a -dark suffix so the two sets cannot overwrite each other.
const bool _dark = bool.fromEnvironment('DARK');
const String _sfx = _dark ? '-dark' : '';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _f('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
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

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        switch (call.method) {
          case 'declination':
            return 4.6;
          case 'heading':
            // A real-looking reading: the phone held a few degrees off the
            // qibla, at the platform's highest accuracy.
            return <String, dynamic>{
              'azimuth': 132.0,
              'accuracy': 3,
              'has': true,
            };
          default:
            return null;
        }
      },
    );
    Directory(_out).createSync(recursive: true);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 5));
    PrayerService.instance.compute();
    Khatma.instance.clock = () => DateTime(2026, 12, 26, 12, 5);
    await Khatma.instance.init();
    await Khatma.instance.clear();
  });

  Future<void> still(WidgetTester tester, String name, Widget home,
      {int settleMs = 1200}) async {
    // Twice the film's 1080x1920: 360x640 dp at 6x, so a push of up to 1.6x
    // still resolves to more than 1080 wide and no Arabic letter is cut at the
    // margin. The layout is the same phone; only the pixel density doubles.
    tester.view.physicalSize = const Size(2160, 4680);
    tester.view.devicePixelRatio = 6.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        darkTheme: IqraTheme.dark(tone: IqraPageTone.night),
        themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: Material(child: home),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: settleMs)));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 120));
    // The day's ayah sheet opens on a cold start. It is not part of any of
    // these screens, so it is closed before the frame is taken - the same way
    // a person closes it - rather than left in the shot.
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      await tester.tapAt(const Offset(180, 40));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 6);
      final ByteData? png =
          await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name$_sfx.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('STILL $_out/$name$_sfx.png');
  }

  testWidgets('tafsir panel', (WidgetTester tester) async {
    // The panel itself, settled. The rise is not a clip: pumping frame by frame
    // while a modal route owns the animation deadlocks the capture loop, so the
    // film gets the panel as a still and the rise is done in the edit.
    tester.view.physicalSize = const Size(2160, 4680);
    tester.view.devicePixelRatio = 6.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        darkTheme: IqraTheme.dark(tone: IqraPageTone.night),
        themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: const ReaderPage(page: 42),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1400)));
    await tester.pump(const Duration(milliseconds: 200));
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      await tester.tapAt(const Offset(180, 40));
      await tester.pump(const Duration(milliseconds: 400));
    }
    final RenderParagraph para = tester
        .renderObjectList<RenderParagraph>(find.byType(RichText))
        .firstWhere((RenderParagraph r) =>
            r.text.style?.fontFamily == IqraFonts.mushaf && r.size.height > 300);
    final Rect box = para.localToGlobal(Offset.zero) & para.size;
    await tester.longPressAt(Offset(box.center.dx, box.center.dy));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 300));
    // ignore: avoid_print
    print('STILL panel=${find.byType(BottomSheet).evaluate().length}');
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 6);
      final ByteData? png =
          await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/st-tafsir$_sfx.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('STILL $_out/st-tafsir.png');
  });

  testWidgets('home', (WidgetTester tester) async {
    await still(tester, 'st-home', const HomePage(), settleMs: 1800);
  });

  testWidgets('adhkar', (WidgetTester tester) async {
    await still(tester, 'st-adhkar', const AdhkarPage());
  });

  testWidgets('prayer times', (WidgetTester tester) async {
    await still(tester, 'st-prayer', const PrayerPage());
  });

  testWidgets('qibla', (WidgetTester tester) async {
    await still(tester, 'st-qibla', const QiblaPage(), settleMs: 1600);
  });

  testWidgets('khatma', (WidgetTester tester) async {
    // A plan under way, not a blank one. The first version of this still
    // started a plan and captured it at ٠ من ٦٠٤, which in a film reads as a
    // feature that does not work rather than a plan not yet begun: the bar is
    // an empty rule and «ما قرأته» is an empty card.
    //
    // So: a 34 day plan over the whole mushaf, ten days in at 18 pages a day.
    // That is 180 of 604 read, a bar at 29.8%, and pagesRead == pace * 9 days,
    // which is exactly what makes the card say «أنت على الخطة تمامًا» instead
    // of ahead or behind. The clock is pinned and moved a day at a time, so the
    // numbers cannot drift with the day the harness happens to run on, and the
    // pages are recorded through the same recordPage the reader calls.
    final DateTime start = DateTime(2026, 12, 18);
    int offset = 0;
    Khatma.instance.clock = () => start.add(Duration(days: offset));
    await Khatma.instance.start(
      fromPage: 1,
      toPage: MushafLayout.instance.count,
      days: 34,
    );
    int page = 1;
    for (offset = 0; offset < 10; offset++) {
      for (int k = 0; k < 18; k++) {
        await Khatma.instance.recordPage(page++);
      }
    }
    await still(tester, 'st-khatma', const KhatmaPage());
    Khatma.instance.clock = DateTime.now;
  });

  testWidgets('reciters', (WidgetTester tester) async {
    await still(tester, 'st-reciters', const RecitersPage());
  });
}
