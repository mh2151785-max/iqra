// Every text on the adhkar screen, with its size, weight and box, in both
// languages: the numbers the "English is not equal, some bigger than others"
// report is about.
//
// Run: flutter test test/_mixed_probe.dart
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
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames;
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

  Future<GlobalKey> pump(WidgetTester tester, int tab, String lang) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    Settings.instance.language = lang;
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

  void dump(WidgetTester tester, String screen) {
    final List<Text> texts = tester.widgetList<Text>(find.byType(Text)).toList();
    for (final Text t in texts) {
      final String? d = t.data ?? t.textSpan?.toPlainText();
      if (d == null || d.trim().isEmpty) continue;
      final double? size = t.style?.fontSize;
      final FontWeight? w = t.style?.fontWeight;
      final Rect r = tester.getRect(find.byWidget(t));
      final String s = d.length > 34 ? '${d.substring(0, 34)}…' : d;
      // ignore: avoid_print
      print('TXT $screen size=${size?.toStringAsFixed(1)} w=${w?.value ?? '-'} '
          'x=${r.left.toStringAsFixed(0)} y=${r.top.toStringAsFixed(0)} '
          'wpx=${r.width.toStringAsFixed(0)} "$s"');
    }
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

  testWidgets('adhkar in English', (WidgetTester tester) async {
    final GlobalKey key = await pump(tester, 3, 'en');
    dump(tester, 'adhkar-en');
    await shoot(tester, key, 'adhkar-en');
  });

  testWidgets('adhkar in Arabic', (WidgetTester tester) async {
    final GlobalKey key = await pump(tester, 3, 'ar');
    dump(tester, 'adhkar-ar');
    await shoot(tester, key, 'adhkar-ar');
  });
}
