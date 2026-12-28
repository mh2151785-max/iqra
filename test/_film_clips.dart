// Real 60 fps captures of the app, one PNG per frame, for the intro film.
//
// Every frame here is drawn by the app itself: the same widgets, the same
// animation curves, the same page-turn physics, at 1080 x 1920 (360 x 640 dp at
// 3x) with no status bar. The frames are assembled into an mp4 afterwards, so
// the result moves at 60 fps instead of cutting between stills.
//
// Run: flutter test test/_record_clips.dart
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
import 'package:iqra/data/bookmarks.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/data/content.dart' show Ayah;
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;

const String _out = '/tmp/film';

/// The heading the mocked compass reports; the qibla clip walks it.
double debugHeading = 96;

Future<void> _font(String fam, List<String> assets) async {
  final FontLoader l = FontLoader(fam);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Future<void> _fontFile(String fam, String path) async {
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
    Settings.instance.language = 'ar';
    await Content.instance.init();
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    await Bookmarks.instance.init();
    await DailyHifz.instance.init();
    await DailyHifz.instance.markShown(DateTime.now());
    PrayerService.clock = () => DateTime(2026, 12, 25, 7);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7));
    PrayerService.instance.compute();
    // The compass and the declination come from the platform channel, and a
    // harness has no sensor behind it. Without an answer here the qibla page
    // waits on a reading that never arrives and the capture loop deadlocks.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.iqra/notifications'), (MethodCall c) async {
      switch (c.method) {
        case 'heading':
          return <String, Object>{'azimuth': 245.0, 'accuracy': 3, 'has': true};
        case 'declination':
          return 4.6;
        default:
          return null;
      }
    });
    Directory(_out).createSync(recursive: true);
  });

  void screen(WidgetTester tester) {
    // 2160x4680: 19.5:9, the shape of a phone made now. A 9:16 surface reads as
    // a tablet on a thin-bezel device, which is exactly what the owner said when
    // he saw the first captures. 360x780 dp at 6x.
    tester.view.physicalSize = const Size(2160, 4680);
    tester.view.devicePixelRatio = 6.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
  }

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

  Future<void> settle(WidgetTester tester, [int ms = 900]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 80));
  }

  /// One frame, straight off the app's own layer.
  Future<void> shot(WidgetTester tester, GlobalKey key, String dir, int i) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 6);
      final ByteData? png =
          await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/f_${i.toString().padLeft(5, '0')}.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      // 2160x3840 is 33 MB of pixels. Held, a clip's frames fill the machine's
      // memory before the clip is over and the runner dies part way through.
      img.dispose();
    });
  }

  Future<GlobalKey> open(WidgetTester tester, Widget home) async {
    screen(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(wrap(home, key));
    await settle(tester, 1200);
    return key;
  }

  testWidgets('clip 1: the recitation and a real page turn',
      (WidgetTester tester) async {
    final String dir = '$_out/clip1';
    Directory(dir).createSync(recursive: true);
    for (final FileSystemEntity f in Directory(dir).listSync()) {
      f.deleteSync();
    }
    final GlobalKey key = await open(tester, const ReaderPage(surah: 2, ayah: 255));
    await settle(tester, 700);
    // The bar is raised so the playing state is visible, then left alone.
    await tester.tapAt(const Offset(180, 320));
    await settle(tester, 600);

    final Recitation? rec = RecitationCatalogue.instance.all.isEmpty
        ? null
        : RecitationCatalogue.instance.all.first;
    // A planted timeline: the app's own index computation reads these timings
    // and moves the wash itself, exactly as it does under a real recitation.
    // Waiting for the real timings to load is what left the wash standing still
    // on ayah 255 for the whole first clip.
    // The timeline is built from the ayahs actually on the page, so the wash
    // lands on a line you can see from the very first frame. The earlier take
    // put the first ayahs of the range on a page the reader was not showing,
    // which is why the wash looked stuck.
    final int page = MushafLayout.instance.pageOfAyah(2, 255);
    final List<Ayah> onPage = MushafLayout.instance.ayahsOfPage(page);
    final int first = onPage.first.ayah;
    AudioService.instance.debugInstallTimings(
      rec: rec!,
      surahNo: 2,
      name: 'البقرة',
      // The timeline runs past the end of this page on purpose: the reader
      // follows the ayah being recited, so it turns the page itself when the
      // recitation crosses into the next one. That is the shot: the whole page
      // moving, not a band hopping between three lines.
      // Only the ayahs this page holds, so the mark moves within one page and
      // the reader never turns it: the capture must show ayah-to-ayah motion
      // on a still page, not a page turn that resets the eye.
      parsed: <AyahTiming>[
        for (int k = 0; k < onPage.length; k++)
          AyahTiming(onPage[k].ayah, k * 2000, k * 2000 + 2000),
      ],
    );
    AudioService.instance.debugSetPlaying(true);
    // The bar reads its total off the file. With no file behind a headless
    // capture it read one second and looked finished from the first frame; the
    // planted length is the clip's own 8 s, so the bar and the timings agree.
    AudioService.instance.debugSetDuration(const Duration(seconds: 8));
    AudioService.instance.debugPosition(Duration.zero);
    // ignore: avoid_print
    print('CLIP1 page=$page first=$first ayahs=${onPage.map((Ayah a) => a.ayah).toList()}');
    await tester.pump(const Duration(milliseconds: 16));

    const Duration base = Duration(milliseconds: 0);
    int i = 0;
    // 5 s of playback: the position walks forward 250 ms a frame, so the wash
    // moves ayah by ayah the way it does under the real recitation.
    for (; i < 500; i++) {
      // 16 ms a frame is real time: one ayah every two seconds, which is the
      // pace the film needs and the pace the index computation expects.
      AudioService.instance
          .debugPosition(base + Duration(milliseconds: i * 16));
      await tester.pump(const Duration(milliseconds: 16));
      await shot(tester, key, dir, i);
    }
    // A hand: one continuous drag from right to left, 15 frames down, then the
    // finger lifts and the page settles on its own physics.
    final TestGesture g = await tester.startGesture(const Offset(320, 400));
    for (int k = 1; k <= 15; k++) {
      await g.moveBy(const Offset(-16, 0));
      await tester.pump(const Duration(milliseconds: 16));
      await shot(tester, key, dir, i++);
    }
    await g.up();
    // No static tail: the flip settles in about 0.4 s and the clip ends there.
    for (int k = 0; k < 26; k++) {
      await tester.pump(const Duration(milliseconds: 16));
      await shot(tester, key, dir, i++);
    }
    AudioService.instance.debugSetPlaying(null);
    AudioService.instance.debugSetDuration(null);
    // ignore: avoid_print
    print('CLIP1 frames=$i');
  });
}
