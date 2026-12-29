// Evidence for the two faults he reported on 29 December: the player that
// "answers but sits still" and the ayahs that "do not get shaded".
//
// One recitation, one page, the app's own bundled timing map, and seven
// positions across al-Fatiha. At each position the frame is captured and the
// mark is MEASURED in the tree: which ayah the service says is current, the
// character range the painter washed, and where that mark sits on the page in
// global coordinates. The frames are the picture; the table is the proof that
// the mark moved from ayah to ayah rather than being drawn once.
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
import 'package:iqra/ui/quran_page.dart'
    show AyahHighlightPainter, ReaderPage, cacheSurahNames;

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
    await cacheSurahNames();
  });

  testWidgets('the mark moves from ayah to ayah as the position advances',
      (WidgetTester tester) async {
    const Recitation rec = Recitation(
      id: 4,
      name: 'أبو بكر الشاطري',
      style: 'مرتل',
      base: 'https://server11.mp3quran.net/shatri/',
      hostCode: 'abubakr-shatri/r1',
    );
    // The map that ships in the app, read the way play() reads it.
    late SurahSource source;
    await tester.runAsync(() async {
      source = await TimingRepository.instance.sourceFor(rec, 1);
    });
    final List<AyahTiming> map = source.timings!;
    expect(map, isNotEmpty, reason: 'the bundled map for al-Fatiha must load');
    // Seven ayahs of al-Fatiha, no basmalah row: the map's own numbers.
    expect(map.where((AyahTiming t) => t.ayah >= 1 && t.ayah <= 7).length, 7);

    final AudioService a = AudioService.instance;
    a.debugInstallTimings(
      rec: rec,
      surahNo: 1,
      name: 'الفاتحة',
      parsed: map,
    );
    a.debugSetPlaying(true);

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 0);
    addTearDown(tester.view.reset);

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
        home: const ReaderPage(page: 1),
      ),
    ));
    Future<void> settle([int ms = 600]) async {
      await tester.runAsync(
          () => Future<void>.delayed(Duration(milliseconds: ms)));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }

    await settle(1400);

    Directory('/downloads/hl').createSync(recursive: true);

    Future<void> shoot(String path) async {
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 2);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    final List<String> rows = <String>[];
    for (final AyahTiming t in map.where((AyahTiming e) => e.ayah >= 1 && e.ayah <= 7)) {
      final int mid = (t.startMs + t.endMs) ~/ 2;
      a.debugPosition(Duration(milliseconds: mid));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));

      // The painter the page actually built, and the box it paints into.
      final Finder marks = find.byWidgetPredicate(
          (Widget w) => w is CustomPaint && w.painter is AyahHighlightPainter);
      expect(marks, findsOneWidget,
          reason: 'ayah ${t.ayah} at ${mid}ms: the page must carry one wash');
      final CustomPaint cp = tester.widget<CustomPaint>(marks);
      final AyahHighlightPainter painter = cp.painter! as AyahHighlightPainter;
      final RenderBox box = tester.renderObject<RenderBox>(marks);
      final List<Rect> rects = painter.markRects(box.size);
      expect(rects, isNotEmpty,
          reason: 'ayah ${t.ayah}: the wash must cover the ayah\'s words');
      final Offset at = box.localToGlobal(rects.first.topLeft);
      final double bottom =
          box.localToGlobal(rects.last.bottomRight).dy;

      expect(a.currentAyah, t.ayah,
          reason: 'position ${mid}ms is inside ayah ${t.ayah}');
      expect(painter.start, greaterThanOrEqualTo(0));
      rows.add('ayah ${t.ayah}  pos ${(mid / 1000).toStringAsFixed(1)}s  '
          'chars ${painter.start}..${painter.end}  '
          'mark y ${at.dy.toStringAsFixed(1)}..${bottom.toStringAsFixed(1)}  '
          'w ${rects.first.width.toStringAsFixed(1)}');

      await shoot('/downloads/hl/f${t.ayah.toString().padLeft(2, '0')}.png');
    }
    // ignore: avoid_print
    print('HIGHLIGHT ${rows.join(' | ')}');
  });
}
