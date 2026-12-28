// Seven screens for the intro film, at 1080 x 2340, with no status bar.
//
// 1080 x 2340 at 3x is a 360 x 780 dp screen, so these are the app's own
// layout, not a phone frame drawn by the harness. `padding` is zero, so no
// status-bar inset is reserved and the screens are drawn edge to edge.
//
// Run: flutter test test/_promo7_shots.dart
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
import 'package:iqra/ui/home_ayah_card.dart';
import 'package:iqra/ui/player_page.dart';
import 'package:iqra/ui/prayer_page.dart' show QiblaPage;
import 'package:iqra/ui/quran_page.dart'
    show
        BookmarksPage,
        ReaderPage,
        SearchPage,
        TafsirPage,
        cacheSurahNames;
import 'package:iqra/ui/adhkar_page.dart' show TasbihPage;

const String _out = '/downloads/promo7';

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
    await _font(
        'UthmanicHafs', <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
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
    Directory(_out).createSync(recursive: true);
  });

  void screen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    // No status bar: no inset reserved at the top.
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
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 80));
  }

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

  Future<GlobalKey> open(WidgetTester tester, Widget home) async {
    screen(tester);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(wrap(home, key));
    await settle(tester, 1200);
    return key;
  }

  testWidgets('1 the ayah being read is washed', (WidgetTester tester) async {
    final GlobalKey key = await open(tester, const ReaderPage(surah: 2, ayah: 255));
    await settle(tester, 700);
    await shoot(tester, key, '1-reader-highlight');
  });

  testWidgets('2 the recitation bar is open', (WidgetTester tester) async {
    final GlobalKey key = await open(tester, const ReaderPage(surah: 2, ayah: 255));
    final Recitation? rec = RecitationCatalogue.instance.all.isEmpty
        ? null
        : RecitationCatalogue.instance.all.first;
    AudioService.instance.recitation = rec;
    AudioService.instance.surah = 2;
    AudioService.instance.surahName = 'البقرة';
    AudioService.instance.currentAyah = 255;
    AudioService.instance.debugSetPlaying(true);
    await settle(tester, 700);
    // The reading bars start hidden - the page is the screen and the chrome is
    // what a tap brings back. One tap in the middle raises both.
    await tester.tapAt(const Offset(180, 390));
    await settle(tester, 600);
    await shoot(tester, key, '2-reader-audio');
    AudioService.instance.debugSetPlaying(null);
  });

  testWidgets('3 the tafsir under an ayah', (WidgetTester tester) async {
    final Ayah? a =
        await tester.runAsync<Ayah?>(() => Content.instance.ayahAt(2, 255));
    final GlobalKey key = await open(tester, TafsirPage(ayah: a!));
    await settle(tester, 1200);
    await shoot(tester, key, '3-tafsir');
  });

  testWidgets('4 search finds al-sabr', (WidgetTester tester) async {
    final GlobalKey key = await open(tester, const SearchPage());
    await tester.enterText(find.byType(TextField).first, 'الصبر');
    await tester.pump();
    // The search runs on submit, not on every keystroke.
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester, 1800);
    await shoot(tester, key, '4-search');
  });

  testWidgets('5 the bookmarks list', (WidgetTester tester) async {
    for (final Bookmark b in List<Bookmark>.of(Bookmarks.instance.items)) {
      await Bookmarks.instance.remove(b.id);
    }
    await Bookmarks.instance
        .add(surah: 2, ayah: 255, page: 42, name: 'آية الكرسي');
    await Bookmarks.instance.add(surah: 18, ayah: 10, page: 296, name: 'الكهف');
    await Bookmarks.instance.add(surah: 36, ayah: 1, page: 440, name: 'يس');
    final GlobalKey key = await open(tester, const BookmarksPage());
    await settle(tester, 800);
    await shoot(tester, key, '5-bookmarks');
  });

  testWidgets('6 the qibla compass', (WidgetTester tester) async {
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.iqra/notifications'),
            (MethodCall call) async {
      calls.add(call);
      switch (call.method) {
        case 'heading':
          // The phone held facing the qibla: the needle is aligned.
          return <String, Object>{
            'azimuth': 137.0,
            'accuracy': 3,
            'has': true,
          };
        case 'declination':
          return 4.6;
      }
      return null;
    });
    final GlobalKey key = await open(tester, const QiblaPage());
    await settle(tester, 1500);
    await shoot(tester, key, '6-qibla');
    // ignore: avoid_print
    print('QIBLA calls=${calls.map((MethodCall c) => c.method).toSet()}');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.iqra/notifications'), null);
  });

  testWidgets('9 the player, with the speed control', (WidgetTester tester) async {
    final Recitation? rec = RecitationCatalogue.instance.all.isEmpty
        ? null
        : RecitationCatalogue.instance.all.first;
    AudioService.instance.recitation = rec;
    AudioService.instance.surah = 2;
    AudioService.instance.surahName = 'البقرة';
    AudioService.instance.currentAyah = 255;
    AudioService.instance.debugSetPlaying(true);
    final GlobalKey key = await open(tester, const PlayerPage());
    await settle(tester, 1000);
    await shoot(tester, key, '9-player-speed');
    AudioService.instance.debugSetPlaying(null);
  });

  testWidgets('7 the salawat counter', (WidgetTester tester) async {
    // The counter is the tasbih screen: the big number he taps. The salawat
    // section on the prayer page is a switch, not a counter, so a frame of it
    // would be a settings row in a film.
    // Counted, not the empty screen. Seeded through the store: 33 taps 40 ms
    // apart landed as ١, because each tap's read-modify-write of the count
    // overlaps the one before it.
    await Settings.instance.setTasbih('سبحان الله', 33, 33);
    final GlobalKey key = await open(tester, const TasbihPage());
    await settle(tester, 900);
    await shoot(tester, key, '7-salawat');
  });

  testWidgets('8 the prayer ayah card', (WidgetTester tester) async {
    // A short verse: the card is 160 dp tall by design, and Ayat al-Kursi is
    // longer than the card - it clipped mid-line in the first attempt.
    final Ayah? a =
        await tester.runAsync<Ayah?>(() => Content.instance.ayahAt(13, 28));
    final GlobalKey key = await open(
      tester,
      Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
            child: HomeAyahCard(
              text: a!.text,
              surahName: 'الرعد',
              ayahNumber: 28,
            ),
          ),
        ),
      ),
    );
    await settle(tester, 800);
    await shoot(tester, key, '8-prayer-ayah-card');
  });
}
