// The end of the verse mark, at 1:1: an ayah whose last line is a word or two,
// and one whose first line is short as well. Rendered from the real reader
// page through the app's own jump.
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
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 5));
    PrayerService.instance.compute();
  });

  final String suffix =
      Platform.environment['MARK_END_SUFFIX'] ?? 'after';

  for (final (String tag, int page, int surah, int ayah) in <(String, int, int, int)>[
    (('short-last', 603, 110, 2)),
    ('short-first', 3, 2, 15),
  ]) {
    testWidgets('mark end $tag', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => RepaintBoundary(
          key: key,
          child: MediaQuery(
            data: MediaQuery.of(c).copyWith(
              padding: const EdgeInsets.only(top: 24),
              viewPadding: const EdgeInsets.only(top: 24),
              textScaler: TextScaler.noScaling,
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: w ?? const SizedBox.shrink(),
            ),
          ),
        ),
        home: ReaderPage(page: page),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 900)));
      await tester.pump(const Duration(milliseconds: 300));
      ReaderPage.jump?.call(page: page, surah: surah, ayah: ayah);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pump(const Duration(milliseconds: 300));

      final List<CustomPaint> paints = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((CustomPaint p) => p.painter is AyahHighlightPainter)
          .toList();
      expect(paints, isNotEmpty);
      final CustomPaint p = paints.first;
      final AyahHighlightPainter hp = p.painter! as AyahHighlightPainter;
      final Size size = tester.getSize(find.byWidget(p));
      final List<Rect> rs = List<Rect>.of(hp.computeMarkLayout(size).rects)
        ..sort((Rect a, Rect b) => a.top.compareTo(b.top));
      print('END $tag rects=${rs.map((Rect r) => 'w${r.width.toStringAsFixed(0)}').join(',')}');

      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 3);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/mark-end-$tag-$suffix.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
