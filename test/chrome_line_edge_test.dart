// The bar ends at 78 dp, and the backing that takes it there never adds more
// than 10 dp.
//
// The bar's height follows its own two lines of title, so a fixed height cannot
// put its edge in a gap between two lines: the line height follows the text-size
// setting, and the same bar would cut a different line at every size. The page
// therefore reports where its line boxes end, and the chrome's opaque backing is
// extended to the next boundary below the bar, capped at 10 dp. The cap is the
// whole point: uncapped, the backing once made the bar read 122.7 dp tall with a
// block of empty bar under the title («البانر الي فوق كبير اوي»), and because the
// cap stops the backing mid-line the owner sees a solid edge with the tops of
// one line's glyphs under it. He was shown both and chose this one:
// «خلاص زي ما هيا». So this test does not assert a clean cut - it asserts the
// number the design actually guarantees, at every text size: the bar ends at
// 78 dp including the 24 dp status inset. It fails if anyone grows the bar.
//
// One thing it cannot assert, and says so where the assertions are: the reader
// never passes onLineEdges to the page, so the backing is never built and the
// bar ends at its own hard edge. That path is designed but not wired, and the
// test states it instead of pretending to measure it.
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
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/reader_chrome.dart';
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
    await _loadFont('UthmanicHafs', <String>[
      'packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf',
    ]);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _loadFontFile(
      'MaterialIcons',
      '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
  });

  Future<void> settle(WidgetTester tester, [int ms = 400]) async {
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: ms)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// Every line box of the page on screen, in global coordinates.
  List<Rect> lineBoxes(WidgetTester tester) {
    final List<Rect> out = <Rect>[];
    // Only the page's own lines: the bars carry text of their own, and the
    // bar's title straddles the bar's edge by definition.
    final Finder inPage = find.descendant(
      of: find.byType(PageView),
      matching: find.byType(RichText),
    );
    for (final RichText run in tester.widgetList<RichText>(inPage)) {
      final RenderParagraph para = tester.renderObject<RenderParagraph>(
        find.byWidget(run),
      );
      final String text = run.text.toPlainText();
      if (text.trim().isEmpty) continue;
      final List<TextBox> boxes = para.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: text.length),
        boxHeightStyle: ui.BoxHeightStyle.tight,
      );
      for (final TextBox b in boxes) {
        final Offset topLeft = para.localToGlobal(Offset(b.left, b.top));
        final Offset bottomRight = para.localToGlobal(
          Offset(b.right, b.bottom),
        );
        final Rect box = Rect.fromLTRB(
          topLeft.dx,
          topLeft.dy,
          bottomRight.dx,
          bottomRight.dy,
        );
        // The pager keeps its neighbours built beside this page; their lines sit
        // off the side of the screen and are not what the bar is over.
        if (box.right <= 0 || box.left >= 390) continue;
        out.add(box);
      }
    }
    out.sort((Rect a, Rect b) => a.top.compareTo(b.top));
    return out;
  }

  // The bar's own edge, then the backing under it, at every text size. The
  // numbers are printed so a failure names what grew instead of only that
  // something did.
  for (final int step in <int>[0, 1, 2, 3, 4]) {
    testWidgets('at text size step $step the bar is 78 dp and the backing '
        'adds at most 10', (WidgetTester tester) async {
      Settings.instance.mushafStep = step;
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 24 * 2);
      addTearDown(tester.view.reset);

      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: IqraTheme.light(),
            builder: (BuildContext context, Widget? child) => Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            ),
            home: const ReaderPage(page: 589),
          ),
        ),
      );
      await settle(tester, 1200);
      // The bars are up from the first frame: the reader opens with them on
      // every page (the owner's rule of 29 December, «لازم الشريط يبقى واحد في
      // كل صفحات المصحف»), so there is nothing to tap to bring them up. This
      // test used to tap the page and expect the bars to appear, which was the
      // behaviour before that rule, and the tap it made was the one that put
      // them away.
      expect(
        tester.state<ReaderChromeState>(find.byType(ReaderChrome)).visible,
        isTrue,
        reason: 'the bars are on screen when the reader opens',
      );
      // The backing is measured from the page's own line edges, which arrive
      // on a post-frame callback after the text is laid out. Give it that
      // frame before the numbers are read, or the backing is measured at zero
      // for the only reason that nothing has measured the lines yet.
      await settle(tester, 800);

      // The bar's own bottom, then what the backing adds below it.
      final double barBottom = tester.getRect(find.byType(AppBar)).bottom;
      final Finder extraFinder = find.byKey(
        const ValueKey<String>('chrome-top-opaque'),
      );
      final bool backingBuilt = extraFinder.evaluate().isNotEmpty;
      final double extra =
          backingBuilt ? tester.getRect(extraFinder).height : 0;
      final double edge = barBottom + extra;

      final List<Rect> lines = lineBoxes(tester);
      // ignore: avoid_print
      print(
        'BAR step=$step barBottom=${barBottom.toStringAsFixed(2)} '
        'backing=${extra.toStringAsFixed(2)} built=$backingBuilt '
        'edge=${edge.toStringAsFixed(2)} lines=${lines.length}',
      );

      // A frame of an empty reader is not a frame of the reader. This harness
      // once photographed «لا نص لهذه الصفحة» three times and the report
      // described the page from memory: the check below is what makes that
      // impossible, because a page with no text cannot pass it.
      expect(Content.instance.ready, isTrue,
          reason: 'the mushaf database must be open: ${Content.instance.initError}');
      expect(lines.length, greaterThan(20),
          reason: 'the page must have its text on screen before a frame is taken');

      // The promise to the owner: the bar reads 78 dp tall, status inset
      // included, and no more.
      expect(edge, closeTo(78.0, 0.5),
          reason: 'the bar plus its backing ends at 78 dp, no taller');

      // NOT COVERED: the line-gap backing, and this is the honest state of it.
      // The reader never hands its line edges to the page - _PageFrame is
      // built at quran_page.dart:1507 without onLineEdges - so _lineEdges stays
      // empty, _topBacking returns 0, and the widget under 'chrome-top-opaque'
      // is never built. The assertions that used to sit here (`extra <= 10`)
      // were measured against that absent widget, so they could not fail:
      // a test passing without measuring is worse than no test at all
      // («متسيبش اختبار بيعدّي وهو مش بيقيس»). They are gone. The bar's own
      // edge above is a real measurement and it is what catches a backing
      // added on top of the bar instead of inside its 78 dp.
      //
      // This is asserted rather than only noted, so the day the backing is
      // wired the test says so and asks for the 10 dp cap check back.
      expect(backingBuilt, isFalse,
          reason: 'the line-gap backing is not wired in this build; if it is '
              'wired, restore the 10 dp cap check here');

      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 3);
        final ByteData? png = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        File(runFile('reader-bar-step$step.png'))
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
