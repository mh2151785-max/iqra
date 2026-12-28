// The two shapes he picked, at the finish he asked for, labelled so he can
// choose between them: beads with real 3D form dropping into a vessel, and
// pen strokes with taper and settling ink.
import 'dart:io';
import 'dart:math' as math;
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

Future<void> _font(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

const int _count = 13;
const int _target = 33;
const String _ui = 'IBMPlexSansArabic';

String _ar(int n) {
  final String d = n.toString();
  final StringBuffer b = StringBuffer();
  for (int i = 0; i < d.length; i++) {
    b.writeCharCode(0x0660 + (d.codeUnitAt(i) - 0x30));
  }
  return b.toString();
}

void _bead(Canvas canvas, Offset c, double r,
    {required Color body, required Color rim, double glow = 0}) {
  if (glow > 0) {
    canvas.drawCircle(
      c,
      r * 1.9,
      Paint()
        ..color = rim.withOpacity(0.30 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.2),
    );
  }
  canvas.drawCircle(
    c + Offset(r * 0.12, r * 0.55),
    r * 0.95,
    Paint()
      ..color = const Color(0xFF000000).withOpacity(0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.40),
  );
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.40, -0.50),
        radius: 1.12,
        colors: <Color>[
          Color.lerp(body, const Color(0xFFFFF4E2), 0.55)!,
          body,
          Color.lerp(body, const Color(0xFF000000), 0.62)!,
        ],
        stops: const <double>[0.0, 0.44, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r)),
  );
  canvas.drawArc(
    Rect.fromCircle(center: c, radius: r * 0.90),
    math.pi * 0.08,
    math.pi * 0.86,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, r * 0.15)
      ..color = rim.withOpacity(0.50)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12),
  );
  canvas.drawCircle(
    c + Offset(-r * 0.32, -r * 0.40),
    r * 0.20,
    Paint()
      ..color = const Color(0xFFFFFFFF).withOpacity(0.80)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List icons = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader mi = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer)));
    await mi.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 26, 21, 40);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 21, 40));
    PrayerService.instance.compute();
  });

  Future<void> frame(
    WidgetTester tester,
    String name,
    Widget Function(BuildContext) build,
  ) async {
    tester.view.physicalSize = const Size(1080, 1560);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    final ThemeData theme = IqraTheme.dark();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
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
      home: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Builder(
            builder: (BuildContext c) => ListView(
              padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
              children: <Widget>[const SizedBox(height: 14), build(c)],
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Widget card(BuildContext c, Widget child, {double height = 300}) {
    final IqraPalette p = c.midad;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: p.heroFill,
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
      ),
      child: child,
    );
  }

  Widget caption(BuildContext c, String label, String title, String note) {
    final IqraPalette p = c.midad;
    final TextTheme t = Theme.of(c).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: IqraSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label,
              style: t.labelMedium?.copyWith(
                  color: p.accent, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(title, style: t.titleSmall?.copyWith(color: p.heroInk)),
          const SizedBox(height: 2),
          Text(note,
              style: t.bodySmall?.copyWith(color: p.heroMuted, height: 1.5)),
        ],
      ),
    );
  }

  testWidgets('picked 1: the vessel', (WidgetTester tester) async {
    await frame(tester, 'misbaha-pick-vessel', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            CustomPaint(
              painter: _VesselBeadsPainter(
                ink: p.heroInk,
                muted: p.heroMuted,
                accent: p.accent,
                gold: IqraPageColors.goldNight,
                body: const Color(0xFF7A4A2A),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(
            c,
            'الخيار ١',
            'الحبات في الوعاء',
            'كل تسبيحة حبة لها جسم وظلّ تلمس قاع الوعاء، تسقط الواحدة تلو '
            'الأخرى، والكتلة نفسها هي العدّ. الحبة الثالثة عشرة في الهواء الآن '
            'وأثرها فوقها.',
          ),
        ],
      );
    });
  });

  testWidgets('picked 2: the pen', (WidgetTester tester) async {
    await frame(tester, 'misbaha-pick-tally', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            height: 260,
            CustomPaint(
              painter: _PenTallyPainter(
                ink: p.heroInk,
                muted: p.heroMuted,
                gold: IqraPageColors.goldNight,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(
            c,
            'الخيار ٢',
            'العدّ بالقلم',
            'كل ضغطة شرطة بقلم: وزن واحد على طولها، مستديرة الطرفين، '
            'والخامسة تقطع الأربع وتغلق المجموعة. '
            'والشرطات تجلس على خطّ خفيف، فهي حبر على ورق لا أعواد في الهواء.',
          ),
        ],
      );
    });
    final Size sz = _PenTallyPainter.lastSize!;
    final StringBuffer b = StringBuffer();
    b.writeln('GEOM w=${sz.width} h=${sz.height} line=${_PenTallyPainter.lineFor(sz)}');
    int i = 0;
    for (final _Mark m in _PenTallyPainter.marksFor(sz)) {
      b.writeln('MARK $i xTop=${m.xTop} xBottom=${m.xBottom} top=${m.top} '
          'bottom=${m.bottom} w=${m.width} cross=${m.cross} gold=${m.gold}');
      i++;
    }
    File('/tmp/tally-geom.txt').writeAsStringSync(b.toString());
    print(b.toString());
  });
}

class _VesselBeadsPainter extends CustomPainter {
  _VesselBeadsPainter({
    required this.ink,
    required this.muted,
    required this.accent,
    required this.gold,
    required this.body,
  });
  final Color ink;
  final Color muted;
  final Color accent;
  final Color gold;
  final Color body;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width * 0.44;
    final double h = size.height * 0.66;
    final Rect box = Rect.fromLTWH((size.width - w) / 2, size.height * 0.20, w, h);
    final RRect jar = RRect.fromRectAndCorners(
      box,
      topLeft: const Radius.circular(30),
      topRight: const Radius.circular(30),
      bottomLeft: const Radius.circular(40),
      bottomRight: const Radius.circular(40),
    );
    // Glass: a soft body, a lighter left edge, and a neck.
    canvas.drawRRect(jar, Paint()..color = const Color(0xFFFFFFFF).withOpacity(0.05));
    final Rect neck = Rect.fromCenter(
      center: Offset(size.width / 2, box.top - 14),
      width: w * 0.44,
      height: 28,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(neck, const Radius.circular(8)),
      Paint()..color = const Color(0xFFFFFFFF).withOpacity(0.05),
    );
    // The pile, clipped to the glass: rows of beads, nearest drawn last.
    final List<Offset> beads = <Offset>[];
    final math.Random rnd = math.Random(11);
    for (int i = 0; i < _count; i++) {
      final int row = i ~/ 4;
      final int inRow = i % 4;
      beads.add(Offset(
        box.left + 30 + inRow * (w - 60) / 3.0 + (rnd.nextDouble() - 0.5) * 7,
        box.bottom - 22 - row * 22.0 + (rnd.nextDouble() - 0.5) * 5,
      ));
    }
    beads.sort((Offset a, Offset b) => a.dy.compareTo(b.dy));
    canvas.save();
    canvas.clipRRect(jar);
    // Contact shade where the mass meets the glass.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(box.center.dx, box.bottom - 12),
        width: w * 0.86,
        height: 26,
      ),
      Paint()
        ..color = const Color(0xFF000000).withOpacity(0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    for (final Offset b in beads) {
      _bead(canvas, b, 9.5, body: body, rim: accent);
    }
    canvas.restore();
    // The bead in the air, with the streak of its fall above it.
    final Offset falling = Offset(box.center.dx - w * 0.12, box.top + 26);
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(
        falling + Offset(0, -i * 11.0),
        9.5 * (1 - 0.16 * i),
        Paint()..color = const Color(0xFFFFFFFF).withOpacity(0.05 * (4 - i)),
      );
    }
    _bead(canvas, falling, 10.5, body: body, rim: accent, glow: 0.7);
    // Glass edge on top of the beads, so they are inside it.
    canvas.drawRRect(
      jar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = muted.withOpacity(0.60),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(neck, const Radius.circular(8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = muted.withOpacity(0.60),
    );
    // A single reflection down the glass's left side.
    canvas.drawLine(
      Offset(box.left + 10, box.top + 24),
      Offset(box.left + 10, box.bottom - 30),
      Paint()
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFFFFFFF).withOpacity(0.10),
    );
    final TextPainter n = TextPainter(
      text: TextSpan(
        text: _ar(_count),
        style: TextStyle(
            fontFamily: _ui,
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: gold),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    n.paint(canvas, Offset(size.width - 20 - n.width, 14));
    final TextPainter of = TextPainter(
      text: TextSpan(
        text: 'من ${_ar(_targetCount)}',
        style: TextStyle(fontFamily: _ui, fontSize: 11, color: muted),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    of.paint(canvas, Offset(size.width - 20 - of.width, 14 + n.height + 2));
  }

  @override
  bool shouldRepaint(covariant _VesselBeadsPainter old) => true;
}

class _PenTallyPainter extends CustomPainter {
  _PenTallyPainter({
    required this.ink,
    required this.muted,
    required this.gold,
  });
  final Color ink;
  final Color muted;
  final Color gold;

  /// One pen stroke: a tapered shape, thin where the nib lands, thick in the
  /// middle of the pull, thin where it lifts, with a slight bow.
  void stroke(Canvas canvas, Offset a, Offset b, Color color,
      {double width = 3.4, double bow = 0.06}) {
    final Offset d = b - a;
    final Offset n = Offset(-d.dy, d.dx) / d.distance;
    final Offset mid = (a + b) / 2 + n * (d.distance * bow);
    final Path left = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(mid.dx + n.dx * width * 0.5,
          mid.dy + n.dy * width * 0.5, b.dx, b.dy);
    final Path right = Path()
      ..moveTo(b.dx, b.dy)
      ..quadraticBezierTo(mid.dx - n.dx * width * 0.5,
          mid.dy - n.dy * width * 0.5, a.dx, a.dy);
    final Path shape = Path.combine(PathOperation.union, left, right)..close();
    canvas.drawPath(shape, Paint()..color = color);
    // The nib's landing and lift, and a little ink settled where it stopped.
    canvas.drawCircle(a, width * 0.16, Paint()..color = color);
    canvas.drawCircle(b, width * 0.20, Paint()..color = color);
    canvas.drawCircle(
      b + n * 0.8,
      width * 0.52,
      Paint()..color = color.withOpacity(0.55),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    const double groupW = 100;
    double x = size.width - 34;
    final double top = size.height * 0.24;
    final double bottom = size.height * 0.72;
    for (int g = 0; g < 3; g++) {
      final int inGroup = math.min(5, _count - g * 5);
      if (inGroup <= 0) break;
      for (int k = 0; k < inGroup; k++) {
        final bool current = g * 5 + k == _count - 1;
        final Color colour = current ? gold : ink.withOpacity(0.90);
        if (k < 4) {
          final double sx = x - k * 15.0;
          stroke(
            canvas,
            Offset(sx + (k.isEven ? 2.0 : -1.0), top + (k.isEven ? 2 : 5)),
            Offset(sx - 2.0, bottom - (k.isOdd ? 3 : 0)),
            colour,
            width: current ? 4.0 : 3.4,
            bow: k.isEven ? 0.05 : -0.04,
          );
        } else {
          stroke(
            canvas,
            Offset(x + 12, bottom - 2),
            Offset(x - 54, top + 12),
            colour,
            width: current ? 4.0 : 3.6,
            bow: -0.03,
          );
        }
      }
      x -= groupW;
    }
    final TextPainter n = TextPainter(
      text: TextSpan(
        text: _ar(_markCount),
        style: TextStyle(
            fontFamily: _ui,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: gold),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    n.paint(canvas, Offset(22, size.height - 30 - n.height));
    final TextPainter of = TextPainter(
      text: TextSpan(
        text: 'من ${_ar(_targetCount)}',
        style: TextStyle(fontFamily: _ui, fontSize: 11, color: muted),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    of.paint(canvas, Offset(22 + n.width + 8, size.height - 30 - of.height + 5));
  }

  @override
  bool shouldRepaint(covariant _PenTallyPainter old) => true;
}
