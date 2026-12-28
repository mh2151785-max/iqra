// The frames for the 1.3.20 round: one per defect the owner reported on
// 27 December, shot on the real screens at 390 x 844.
//
// Run: flutter test test/_qa_frames.dart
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
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/bookmarks.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/prayer_page.dart' show AlertsPage;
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
    String lang = 'ar',
  }) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    Settings.instance.language = lang;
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
        home: home,
      ),
    ));
    await settle(tester, 1200);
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

  /// The countdown ring's own numbers, read off the render tree.
  void ringNumbers(WidgetTester tester, String screen) {
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = t.data;
      if (d == null) continue;
      if (d.contains('h ') || d.contains(':') || d.contains('متبقي')) {
        // ignore: avoid_print
        print('RING $screen "$d" size=${t.style?.fontSize} '
            'w=${t.style?.fontWeight?.value}');
      }
    }
  }

  testWidgets('home: the ring, Arabic', (WidgetTester tester) async {
    RootShell.tab.value = 0;
    final GlobalKey key = await pump(tester, const RootShell());
    ringNumbers(tester, 'ar');
    await shoot(tester, key, 'home-ring-ar');
  });

  testWidgets('home: the ring, English', (WidgetTester tester) async {
    RootShell.tab.value = 0;
    final GlobalKey key = await pump(tester, const RootShell(), lang: 'en');
    ringNumbers(tester, 'en');
    await shoot(tester, key, 'home-ring-en');
  });

  testWidgets('hub: the card follows the saved position',
      (WidgetTester tester) async {
    // A position that is not the one he reported, saved the way the reader
    // saves it.
    await Settings.instance.setReadingPosition(100, 4, 135);
    RootShell.tab.value = 2;
    final GlobalKey key = await pump(tester, const RootShell());
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      if (t.data != null && t.data!.contains('صفحة')) {
        // ignore: avoid_print
        print('HUB "${t.data}"');
      }
    }
    await shoot(tester, key, 'hub-position');
  });

  testWidgets('adhkar: no dhikr means no trailing dot',
      (WidgetTester tester) async {
    // «بدون ذكر»: the state that produced «0 / 33 ·».
    await Settings.instance.setTasbih('', 0, 33);
    RootShell.tab.value = 3;
    final GlobalKey key = await pump(tester, const RootShell());
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      if (t.data != null && t.data!.contains('/')) {
        // ignore: avoid_print
        print('TASBIH "${t.data}" endsWithDot=${t.data!.trim().endsWith('·')}');
      }
    }
    await shoot(tester, key, 'adhkar-no-dhikr');
  });

  testWidgets('alerts: what two a day means', (WidgetTester tester) async {
    await Settings.instance.setDailyMessageNotify(true);
    final GlobalKey key = await pump(tester, const AlertsPage());
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump(const Duration(milliseconds: 100));
    // The daily message's own card sits low on the page.
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await settle(tester, 500);
    await shoot(tester, key, 'alerts-per-day');
  });
}
