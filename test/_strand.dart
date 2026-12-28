// The strand: thirty-three beads on a closed loop, the counted ones in accent.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'support/run_dir.dart';

class _Strand extends CustomPainter {
  _Strand(this.p, this.counted);
  final IqraPalette p;
  final int counted;

  @override
  void paint(Canvas canvas, Size s) {
    final Offset c = Offset(s.width / 2, s.height / 2);
    final double r = math.min(s.width, s.height) / 2 - 6;
    const int n = 33;
    final double step = 2 * math.pi / n;
    final double spacing = 2 * math.pi * r / n;
    final double br = spacing * 0.40;
    // the string between the beads
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, br * 0.22)
        ..color = p.hairline,
    );
    for (int i = 0; i < n; i++) {
      final double a = -math.pi / 2 + i * step;
      final Offset pos = c + Offset(math.cos(a) * r, math.sin(a) * r);
      final bool on = i < counted;
      final bool current = i == counted - 1;
      final double rr = current ? br * 1.18 : br;
      // the light: one direction, upper left
      canvas.drawCircle(
        pos,
        rr,
        Paint()
          ..shader = ui.Gradient.radial(
            pos + Offset(-rr * 0.35, -rr * 0.4),
            rr * 1.5,
            on
                ? <Color>[
                    Colors.white,
                    p.accent,
                    Color.alphaBlend(Colors.black.withAlpha(90), p.accent),
                  ]
                : <Color>[
                    Colors.white.withAlpha(120),
                    p.surfaceSunken,
                    Colors.black.withAlpha(120),
                  ],
            <double>[0.0, 0.5, 1.0],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final FontLoader l = FontLoader('IBMPlexSansArabic');
    l.addFont(Future<ByteData>.value(
        await rootBundle.load('packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf')));
    await l.load();
  });

  for (final (String tag, double box) in <(String, double)>[
    ('300', 300),
    ('card', 132),
  ]) {
    testWidgets('strand $tag', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.dark(tone: IqraPageTone.night),
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Builder(builder: (BuildContext context) {
            final IqraPalette p = context.midad;
            final double r = box / 2 - 6;
            final double spacing = 2 * math.pi * r / 33;
            // ignore: avoid_print
            print('STRAND $tag box=$box loopR=${r.toStringAsFixed(1)} '
                'arcPerBead=${spacing.toStringAsFixed(2)} '
                'beadD=${(spacing * 0.8).toStringAsFixed(2)}');
            return Scaffold(
              backgroundColor: p.surface,
              body: Center(
                child: SizedBox(
                  width: box,
                  height: box,
                  child: CustomPaint(painter: _Strand(p, 12)),
                ),
              ),
            );
          }),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 80));
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image img = await b.toImage(pixelRatio: 3);
        final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
        File(runFile('strand-$tag.png')).writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
