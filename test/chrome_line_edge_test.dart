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
// two numbers the design actually guarantees, at every text size: the bar ends
// at 78 dp including the 24 dp status inset, and the backing below it never
// exceeds 10 dp. It fails if anyone widens the backing or grows the bar.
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
      final double extra = extraFinder.evaluate().isEmpty
          ? 0
          : tester.getRect(extraFinder).height;
      final double edge = barBottom + extra;

      final List<Rect> lines = lineBoxes(tester);
      // ignore: avoid_print
      print(
        'BAR step=$step barBottom=${barBottom.toStringAsFixed(2)} '
        'backing=${extra.toStringAsFixed(2)} '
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

      // The cap's purpose. A backing wider than this is the 122.7 dp bar he
      // called too tall, and a backing of zero is a bar that cuts a line in
      // half where the page had a gap to offer.
      expect(extra, lessThanOrEqualTo(10.05),
          reason: 'the backing below the bar never exceeds 10 dp');
      expect(extra, greaterThanOrEqualTo(0.0));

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
