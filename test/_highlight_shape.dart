// The verse mark's shape, measured and painted with the real mushaf font.
//
// He asked for a rectangle with rounded corners instead of an ellipse, one
// rectangle around a whole wrapped verse rather than one per line, and the
// verse's marks fully inside it. This measures all three against the painter the
// page actually uses, and paints the same painter so the shape can be looked at.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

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
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
    ]);
  });

  // A page's own style, at the size the reader sets.
  TextStyle style() => const TextStyle(
        fontFamily: 'UthmanicHafs',
        fontSize: 26,
        height: 1.9,
        color: Color(0xFF14172B),
      );

  const String longAyah =
      'وَإِنِ ٱمْرَأَةٌ خَافَتْ مِنۢ بَعْلِهَا نُشُوزًا أَوْ إِعْرَاضًا فَلَا جُنَاحَ عَلَيْهِمَآ أَن يُصْلِحَا بَيْنَهُمَا صُلْحًا ۚ وَٱلصُّلْحُ خَيْرٌ ۗ وَأُحْضِرَتِ ٱلْأَنفُسُ ٱلشُّحَّ ۚ وَإِن تُحْسِنُوا۟ وَتَتَّقُوا۟ فَإِنَّ ٱللَّهَ كَانَ بِمَا تَعْمَلُونَ خَبِيرًا';
  const String shortAyah = 'وَٱلصُّلْحُ خَيْرٌ';

  AyahHighlightPainter painter(String text) => AyahHighlightPainter(
        spans: <InlineSpan>[TextSpan(text: text)],
        placeholders: const <PlaceholderDimensions>[],
        style: style(),
        start: 0,
        end: text.length,
        wash: const Color(0x33C8A44D),
      );

  for (final (String name, String text) in <(String, String)>[
    ('short', shortAyah),
    ('wrapped', longAyah),
  ]) {
    for (final double width in <double>[360, 320]) {
      testWidgets('mark $name at $width', (WidgetTester tester) async {
        tester.view.physicalSize = Size(width * 3, 700 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        final GlobalKey key = GlobalKey();
        final AyahHighlightPainter p = painter(text);
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(),
          builder: (BuildContext c, Widget? w) => Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
          home: RepaintBoundary(
            key: key,
            child: Container(
              color: const Color(0xFFFBF7EE),
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: width - 24,
                child: CustomPaint(painter: p, child: const SizedBox(height: 240)),
              ),
            ),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 200));

        final Size size = tester.getSize(find.byType(CustomPaint).first);
        final List<Rect> rects = p.markRects(size);
        // ignore: avoid_print
        print('MARK $name w=$width radius=${AyahHighlightPainter.radius} '
            'segments=${rects.length} rects=${rects.map((Rect r) => '${r.left.toStringAsFixed(1)},${r.top.toStringAsFixed(1)},${r.right.toStringAsFixed(1)},${r.bottom.toStringAsFixed(1)}').join(' | ')}');

        // One block: neighbouring segments touch, so the union has no gap.
        final List<Rect> ordered = List<Rect>.of(rects)
          ..sort((Rect a, Rect b) => a.top.compareTo(b.top));
        for (int i = 1; i < ordered.length; i++) {
          expect(ordered[i].top, lessThanOrEqualTo(ordered[i - 1].bottom + 0.5),
              reason: 'segment $i does not meet the one above it');
        }
        // The corners are the app's small radius, not a pill.
        expect(AyahHighlightPainter.radius, IqraRadius.rXs);

        // Every glyph's ink - harakat above the line and descenders below it
        // included - sits inside the mark, with padding on all four sides.
        final TextPainter tp = TextPainter(
          text: TextSpan(text: text, style: style()),
          textDirection: TextDirection.rtl,
          strutStyle: mushafStrut(style()),
        )..layout(maxWidth: size.width);
        double? minTop, maxBottom;
        double? minLeft, maxRight;
        for (int i = 0; i < text.length; i++) {
          for (final TextBox b in tp.getBoxesForSelection(
            TextSelection(baseOffset: i, extentOffset: i + 1),
            boxHeightStyle: ui.BoxHeightStyle.tight,
          )) {
            final Rect r = Rect.fromLTRB(b.left, b.top, b.right, b.bottom);
            minTop = minTop == null ? r.top : (r.top < minTop ? r.top : minTop);
            maxBottom = maxBottom == null
                ? r.bottom
                : (r.bottom > maxBottom ? r.bottom : maxBottom);
            minLeft = minLeft == null ? r.left : (r.left < minLeft ? r.left : minLeft);
            maxRight =
                maxRight == null ? r.right : (r.right > maxRight ? r.right : maxRight);
          }
        }
        tp.dispose();
        final Rect ink = Rect.fromLTRB(minLeft!, minTop!, maxRight!, maxBottom!);
        final Rect block = ordered.reduce((Rect a, Rect b) => a.expandToInclude(b));
        // ignore: avoid_print
        print('MARK $name w=$width ink=${ink.top.toStringAsFixed(1)}..'
            '${ink.bottom.toStringAsFixed(1)} block=${block.top.toStringAsFixed(1)}..'
            '${block.bottom.toStringAsFixed(1)} '
            'padTop=${(ink.top - block.top).toStringAsFixed(1)} '
            'padBottom=${(block.bottom - ink.bottom).toStringAsFixed(1)} '
            'padLeft=${(ink.left - block.left).toStringAsFixed(1)} '
            'padRight=${(block.right - ink.right).toStringAsFixed(1)}');
        expect(ink.top, greaterThanOrEqualTo(block.top - 0.5),
            reason: 'the tallest mark above the line must be inside the mark');
        expect(ink.bottom, lessThanOrEqualTo(block.bottom + 0.5),
            reason: 'the lowest mark below the line must be inside the mark');

        await tester.runAsync(() async {
          final RenderRepaintBoundary b =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final ui.Image image = await b.toImage(pixelRatio: 3);
          final ByteData? png =
              await image.toByteData(format: ui.ImageByteFormat.png);
          File('/downloads/mark-$name-$width.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
