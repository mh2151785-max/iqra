// The vessel, one idea: a front wall in front of the pile.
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

Future<void> _font(String f, List<String> a) async {
  final FontLoader l = FontLoader(f);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

class _Jar extends CustomPainter {
  _Jar(this.p);
  final IqraPalette p;

  @override
  void paint(Canvas canvas, Size s) {
    final double w = s.width;
    final double h = s.height;
    final Offset c = Offset(w / 2, h * 0.56);
    final double rj = w * 0.30; // jar radius
    // contact shadow
    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w / 2, h * 0.56 + rj * 0.98),
          width: rj * 2.1,
          height: rj * 0.42),
      Paint()
        ..color = Colors.black.withAlpha(120)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    // the back of the jar
    canvas.drawOval(
      Rect.fromCenter(center: c, width: rj * 2, height: rj * 1.9),
      Paint()
        ..shader = ui.Gradient.linear(
          c + Offset(0, -rj),
          c + Offset(0, rj),
          <Color>[p.surfaceRaised, p.surface, Colors.black.withAlpha(160)],
          <double>[0.0, 0.5, 1.0],
        ),
    );

    // the pile: back rows first, each bead shadowed onto what is behind it
    const List<double> rows = <double>[0.30, 0.52, 0.74];
    const List<int> counts = <int>[5, 4, 3];
    final List<Offset> beads = <Offset>[];
    for (int r = 0; r < rows.length; r++) {
      for (int i = 0; i < counts[r]; i++) {
        final double dx = (i - (counts[r] - 1) / 2) * rj * 0.52;
        final double dy = rj * (rows[r] - 0.55) + (r.isEven ? 0 : rj * 0.05);
        beads.add(c + Offset(dx, dy));
      }
    }
    for (int i = 0; i < beads.length; i++) {
      final Offset b = beads[i];
      final double br = rj * 0.19;
      // shadow cast onto what is behind and below
      canvas.drawOval(
        Rect.fromCenter(
            center: b + Offset(br * 0.35, br * 0.5),
            width: br * 2.3,
            height: br * 1.5),
        Paint()
          ..color = Colors.black.withAlpha(110)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      // the bead itself: one light, upper left
      canvas.drawCircle(
        b,
        br,
        Paint()
          ..shader = ui.Gradient.radial(
            b + Offset(-br * 0.35, -br * 0.42),
            br * 1.35,
            <Color>[
              Colors.white.withAlpha(230),
              i.isEven ? const Color(0xFFE8C9A8) : const Color(0xFFD9B48F),
              Colors.black.withAlpha(200),
            ],
            <double>[0.0, 0.45, 1.0],
          ),
      );
    }

    // the front wall: the bottom of the jar, over the pile, with its own light
    final Path wall = Path()
      ..moveTo(c.dx - rj, c.dy + rj * 0.05)
      ..quadraticBezierTo(c.dx, c.dy + rj * 1.25, c.dx + rj, c.dy + rj * 0.05)
      ..lineTo(c.dx + rj, c.dy + rj * 0.95)
      ..quadraticBezierTo(c.dx, c.dy + rj * 1.75, c.dx - rj, c.dy + rj * 0.95)
      ..close();
    canvas.save();
    canvas.clipPath(wall);
    // what shows through: the pile, dimmed and slightly shifted = refraction
    canvas.drawRect(
      Rect.fromLTRB(0, c.dy - rj, w, h),
      Paint()..color = Colors.white.withAlpha(28),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, c.dy - rj, w, h),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, c.dy + rj * 0.05),
          Offset(0, h),
          <Color>[
            Colors.white.withAlpha(90),
            p.surface.withAlpha(150),
            Colors.black.withAlpha(60),
          ],
          <double>[0.0, 0.55, 1.0],
        ),
    );
    canvas.restore();
    // the wall's own highlight
    canvas.drawPath(
      wall,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withAlpha(150),
    );
    // the jar's rim light, both sides
    canvas.drawArc(
      Rect.fromCenter(center: c, width: rj * 2, height: rj * 1.9),
      math.pi * 0.95,
      math.pi * 0.5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = Colors.white.withAlpha(110),
    );
    canvas.drawArc(
      Rect.fromCenter(center: c, width: rj * 2, height: rj * 1.9),
      math.pi * 1.6,
      math.pi * 0.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withAlpha(60),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
    ]);
  });

  for (final (String tag, double box) in <(String, double)>[
    ('300', 300),
    ('card', 132),
  ]) {
    testWidgets('vessel $tag', (WidgetTester tester) async {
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
            return Scaffold(
              backgroundColor: p.surface,
              body: Center(
                child: SizedBox(
                  width: box,
                  height: box,
                  child: CustomPaint(painter: _Jar(p)),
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
        File(runFile('vessel-wall-$tag.png')).writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
