// Frames for the daily message: the card in a morning window, the card in an
// evening window, and the message itself with its tafsir and its buttons.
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
import 'package:iqra/data/daily_message.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/ui/daily_message_page.dart';
import 'package:iqra/ui/home_ayah_card.dart';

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
  });

  Future<void> settle(WidgetTester tester, [int ms = 500]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> shoot(GlobalKey key, String path) async {
    final RenderRepaintBoundary b =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image image = await b.toImage(pixelRatio: 3);
    final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(png!.buffer.asUint8List());
  }

  Future<Map<String, int>> counts() async {
    final Map<String, int> out = <String, int>{};
    for (final String slug in <String>['evening', 'sleep']) {
      int total = 0;
      for (final AdhkarChapter c in await Content.instance.adhkarChapters(slug)) {
        total += c.itemCount;
      }
      if (total > 0) out[slug] = total;
    }
    return out;
  }

  testWidgets('card in a morning window, card at night, and the message itself',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final Map<String, int> c = <String, int>{};
    await tester.runAsync(() async => c.addAll(await counts()));
    // ignore: avoid_print
    print('DAILYFRAMES corpus=$c');

    // Morning: Fajr has come in, sunrise has not.
    final DateTime morning = DateTime(2026, 12, 26, 5, 40);
    await tester.runAsync(() => HomeAyahCache.instance.preload(morning));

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
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Center(child: HomeAyahSection(now: morning)),
          ),
        ),
      ),
    ));
    await settle(tester, 700);
    await tester.runAsync(() => shoot(key, '/downloads/daily-card-morning.png'));

    // Night: after Isha, which is the sleep window when the corpus has it.
    final DateTime night = DateTime(2026, 12, 26, 21, 30);
    await tester.runAsync(() => HomeAyahCache.instance.preload(night));
    final GlobalKey key2 = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key2,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Center(child: HomeAyahSection(now: night)),
          ),
        ),
      ),
    ));
    await settle(tester, 700);
    await tester.runAsync(() => shoot(key2, '/downloads/daily-card-night.png'));

    // The message itself, opened from the morning card.
    final ({DailyMessage message, Ayah? ayah, String surahName})?
        m = HomeAyahCache.instance.forDay(night);
    final GlobalKey key3 = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key3,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: DailyMessagePage(
          message: m!.message,
          text: m.ayah!.text,
          reference: '',
          surahName: m.surahName,
          ayah: m.ayah,
        ),
      ),
    ));
    await settle(tester, 900);
    await tester.runAsync(() => shoot(key3, '/downloads/daily-message-page.png'));

    // The message itself, opened from the morning card.
    final ({DailyMessage message, Ayah? ayah, String surahName})?
        held = HomeAyahCache.instance.forDay(morning);
    // ignore: avoid_print
    print('DAILYFRAMES morning slot=${held?.message.slot.name} ayah=${held?.ayah?.ayah}');
  });
}
