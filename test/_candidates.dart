// Nine candidates for the three visual items, drawn on the app's own dark
// surface at 390 dp so the owner can judge them by eye.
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

Future<void> _font(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Future<void> _fontFile(String family, String path) async {
  final Uint8List b = File(path).readAsBytesSync();
  final FontLoader l = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(b.buffer)));
  await l.load();
}

class _TimerPainter extends CustomPainter {
  _TimerPainter(this.variant, this.p, this.accent);
  final int variant;
  final MidadPalette p;
  final Color accent;
  @override
  void paint(Canvas canvas, Size s) {
    final Offset c = Offset(s.width / 2, s.height / 2);
    final double r = math.min(s.width, s.height) / 2 - 10;
    final double t = 0.62;
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = p.hairline;
    canvas.drawCircle(c, r, track);
    if (variant == 0) {
      final Paint arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = accent;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r),
          -math.pi / 2, 2 * math.pi * t, false, arc);
      final double a = -math.pi / 2 + 2 * math.pi * t;
      canvas.drawCircle(
          c + Offset(math.cos(a) * r, math.sin(a) * r), 5, Paint()..color = accent);
    } else if (variant == 1) {
      for (int i = 0; i < 60; i++) {
        final double a = -math.pi / 2 + i * 2 * math.pi / 60;
        final bool on = i < (60 * t);
        final Paint tick = Paint()
          ..strokeWidth = on ? 3.2 : 2.0
          ..strokeCap = StrokeCap.round
          ..color = on ? accent : p.hairline;
        canvas.drawLine(
          c + Offset(math.cos(a) * (r - 7), math.sin(a) * (r - 7)),
          c + Offset(math.cos(a) * (r + 3), math.sin(a) * (r + 3)),
          tick,
        );
      }
    } else {
      final Paint arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = accent.withAlpha(120);
      canvas.drawArc(Rect.fromCircle(center: c, radius: r),
          -math.pi / 2, 2 * math.pi * t, false, arc);
      final double a = -math.pi / 2 + 2 * math.pi * t;
      final Offset head = c + Offset(math.cos(a) * r, math.sin(a) * r);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: head, width: 26, height: 9),
              const Radius.circular(5)),
          Paint()..color = accent);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.variant, this.p, this.accent);
  final int variant;
  final MidadPalette p;
  final Color accent;
  @override
  void paint(Canvas canvas, Size s) {
    final Offset c = Offset(s.width / 2, s.height / 2);
    final double r = math.min(s.width, s.height) / 2 - 12;
    const double t = 0.34;
    if (variant == 0) {
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 14
            ..color = p.hairline);
      final Paint arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..color = accent;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r),
          -math.pi / 2, 2 * math.pi * t, false, arc);
    } else if (variant == 1) {
      // A stroke whose width breathes: thin at the tail, thick at the head.
      for (int i = 0; i < 90; i++) {
        final double f = i / 90;
        if (f > t) break;
        final double a = -math.pi / 2 + f * 2 * math.pi;
        final double w = 4 + 12 * math.pow(f / t, 1.6);
        canvas.drawCircle(
          c + Offset(math.cos(a) * r, math.sin(a) * r),
          w / 2,
          Paint()..color = accent,
        );
      }
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 14
            ..color = p.hairline);
    } else {
      for (int i = 0; i < 40; i++) {
        final double a = -math.pi / 2 + i * 2 * math.pi / 40;
        final bool on = i < 40 * t;
        final Offset pos = c + Offset(math.cos(a) * r, math.sin(a) * r);
        canvas.drawCircle(
            pos, on ? 5.2 : 3.4, Paint()..color = on ? accent : p.hairline);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _VesselPainter extends CustomPainter {
  _VesselPainter(this.variant, this.p, this.accent);
  final int variant;
  final MidadPalette p;
  final Color accent;
  @override
  void paint(Canvas canvas, Size s) {
    final Offset c = Offset(s.width / 2, s.height / 2 + 10);
    final double r = math.min(s.width, s.height) / 2 - 24;
    // contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(0, r + 12), width: r * 2.1, height: r * 0.5),
      Paint()
        ..color = Colors.black.withAlpha(90)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    if (variant == 0) {
      // Dark glass: a body that is mostly the room, one hard specular, one rim.
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = ui.Gradient.linear(
            c + Offset(-r, -r),
            c + Offset(r, r),
            <Color>[p.surface, p.surfaceSunken, Colors.black.withAlpha(180)],
            <double>[0.0, 0.55, 1.0],
          ),
      );
      canvas.drawCircle(
        c + Offset(-r * 0.38, -r * 0.42),
        r * 0.22,
        Paint()
          ..shader = ui.Gradient.radial(
              c + Offset(-r * 0.38, -r * 0.42), r * 0.24,
              <Color>[Colors.white.withAlpha(220), Colors.white.withAlpha(0)]),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withAlpha(70),
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r - 1),
        math.pi * 0.15,
        math.pi * 0.7,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = accent.withAlpha(150),
      );
    } else if (variant == 1) {
      // Matte stone, key light from the upper left, no specular.
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = ui.Gradient.linear(
            c + Offset(-r, -r),
            c + Offset(r * 0.6, r),
            <Color>[p.surfaceSunken, p.surface, Colors.black.withAlpha(150)],
            <double>[0.0, 0.45, 1.0],
          ),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.black.withAlpha(60),
      );
      for (int i = 0; i < 12; i++) {
        final double a = i * 2 * math.pi / 12;
        final Offset pos = c + Offset(math.cos(a) * r * 0.66, math.sin(a) * r * 0.66);
        canvas.drawCircle(pos, r * 0.12,
            Paint()..color = i % 3 == 0 ? accent : p.hairline);
      }
    } else {
      // Brushed metal: a hard band of light and a dark rim.
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = ui.Gradient.sweep(
            c,
            <Color>[
              Colors.white.withAlpha(30),
              Colors.white.withAlpha(140),
              p.surfaceSunken,
              Colors.black.withAlpha(170),
              Colors.white.withAlpha(30),
            ],
            <double>[0.0, 0.22, 0.5, 0.78, 1.0],
          ),
      );
      canvas.drawCircle(
        c,
        r * 0.55,
        Paint()..color = p.surface.withAlpha(220),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = Colors.white.withAlpha(120),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
    ]);
    await _fontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  });

  const Map<String, String> names = <String, String>{
    'timer': 'timer',
    'ring': 'ring',
    'vessel': 'vessel',
  };

  for (final String kind in names.keys) {
    for (int v = 0; v < 3; v++) {
      testWidgets('$kind $v', (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.reset);
        final GlobalKey key = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: IqraTheme.dark(tone: IqraPageTone.ink),
            builder: (BuildContext context, Widget? child) => Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            ),
            home: Builder(builder: (BuildContext context) {
              final MidadPalette p = context.midad;
              return Scaffold(
                backgroundColor: p.surface,
                body: Center(
                  child: SizedBox(
                    width: 300,
                    height: 300,
                    child: CustomPaint(
                      painter: kind == 'timer'
                          ? _TimerPainter(v, p, p.accent)
                          : kind == 'ring'
                              ? _RingPainter(v, p, p.accent)
                              : _VesselPainter(v, p, p.accent),
                    ),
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
          final ui.Image img = await b.toImage(pixelRatio: 2);
          final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
          File(runFile('cand-$kind-$v.png')).writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
