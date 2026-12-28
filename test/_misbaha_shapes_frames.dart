// The two additions beside the misbaha: three treatments of a 3D animated
// strand, and three separate concepts for a second shape. Nothing here is
// wired into the app; each frame is drawn so a choice can be made first.
//
// Everything is drawn on the app's real dark surface with the palette's own
// colours. The beads are shaded with a radial body gradient, a cast shadow and
// a rim light, and their size follows their depth, because a flat circle of
// dots is exactly what he rejected.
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
    tester.view.physicalSize = const Size(1080, 1500);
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

  // --------------------------------------------------------------- pieces

  /// One bead as a lit solid: a soft cast shadow under it, a body gradient
  /// whose light comes from the upper left, and a specular dot.
  void bead(
    Canvas canvas,
    Offset c,
    double r, {
    required Color body,
    required Color rim,
    double glow = 0,
  }) {
    if (r <= 0) return;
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
      c + Offset(r * 0.10, r * 0.55),
      r * 0.98,
      Paint()
        ..color = const Color(0xFF000000).withOpacity(0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.42),
    );
    final Rect box = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.52),
          radius: 1.15,
          colors: <Color>[
            Color.lerp(body, const Color(0xFFFFF3E0), 0.55)!,
            body,
            Color.lerp(body, const Color(0xFF000000), 0.62)!,
          ],
          stops: const <double>[0.0, 0.42, 1.0],
        ).createShader(box),
    );
    // Rim light: the surface the card sits on, wrapping the lower edge.
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.90),
      math.pi * 0.10,
      math.pi * 0.85,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, r * 0.16)
        ..color = rim.withOpacity(0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
    canvas.drawCircle(
      c + Offset(-r * 0.34, -r * 0.42),
      r * 0.20,
      Paint()
        ..color = const Color(0xFFFFFFFF).withOpacity(0.85)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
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

  Widget caption(BuildContext c, String title, String note) {
    final IqraPalette p = c.midad;
    final TextTheme t = Theme.of(c).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: IqraSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title,
              style: t.titleSmall?.copyWith(color: p.heroInk)),
          const SizedBox(height: 2),
          Text(note,
              style: t.bodySmall?.copyWith(color: p.heroMuted, height: 1.5)),
        ],
      ),
    );
  }

  // ------------------------------------------------- three strand treatments

  testWidgets('strand A: hanging loop', (WidgetTester tester) async {
    await frame(tester, 'misbaha-strand-a', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            CustomPaint(
              painter: _StrandLoopPainter(
                ink: p.heroInk,
                muted: p.heroMuted,
                body: const Color(0xFF6B4526),
                rim: p.accent,
                gold: IqraPageColors.goldNight,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(c, 'الحلقة المعلّقة',
              'الخيط يتدلّى من أعلى البطاقة، والخرزات تكبر كلما اقتربت منك، '
              'وحبة واحدة مضاءة تحت العدّاد مباشرة.'),
        ],
      );
    });
  });

  testWidgets('strand B: coiled', (WidgetTester tester) async {
    await frame(tester, 'misbaha-strand-b', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            CustomPaint(
              painter: _StrandCoilPainter(
                ink: p.heroInk,
                muted: p.heroMuted,
                body: const Color(0xFF3E4A63),
                rim: p.accent,
                gold: IqraPageColors.goldNight,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(c, 'الملتفّة',
              'السبحة موضوعة على السطح وملتفّة على نفسها: الطبقة القريبة أكبر '
              'وأوضح، والتي خلفها أصغر وأغمق، فالعين تقرأ العمق.'),
        ],
      );
    });
  });

  testWidgets('strand C: draped', (WidgetTester tester) async {
    await frame(tester, 'misbaha-strand-c', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            CustomPaint(
              painter: _StrandDrapePainter(
                ink: p.heroInk,
                muted: p.heroMuted,
                body: const Color(0xFF5A3A2A),
                rim: p.accent,
                gold: IqraPageColors.goldNight,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(c, 'المنسدلة',
              'الخيط يعبر البطاقة من طرف لطرف، وأوسطه أقرب إليك، والحبة '
              'المعدودة تُسحب للأمام مع أثر خفيف يبيّن أنها في طريقها للاستقرار.'),
        ],
      );
    });
  });

  // -------------------------------------------------- three second shapes

  testWidgets('shape A: tally', (WidgetTester tester) async {
    await frame(tester, 'misbaha-shape-a', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            height: 240,
            CustomPaint(
              painter: _TallyPainter(
                ink: p.heroInk,
                muted: p.heroMuted,
                gold: IqraPageColors.goldNight,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(c, 'العدّ بالقلم',
              'كل ضغطة شرطة تُرسم كما تُرسم على الورق، خمسة في كل مجموعة. '
              'العدد مقروء من الشكل نفسه بلا رقم كبير ولا إطار.'),
        ],
      );
    });
  });

  testWidgets('shape B: the dhikr fills', (WidgetTester tester) async {
    await frame(tester, 'misbaha-shape-b', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            height: 240,
            CustomPaint(
              painter: _PhraseFillPainter(
                ink: p.heroInk,
                muted: p.heroMuted,
                gold: IqraPageColors.goldNight,
                accent: p.accent,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(c, 'الذكر نفسه هو العدّاد',
              'الضغط يملأ كلمات الذكر بالذهبي من أولها، فالعدّ صار في العبارة '
              'لا حولها. لا زرّ ولا حلقة: النص هو العدّاد.'),
        ],
      );
    });
  });

  testWidgets('shape C: the jar fills', (WidgetTester tester) async {
    await frame(tester, 'misbaha-shape-c', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            height: 260,
            CustomPaint(
              painter: _JarPainter(
                ink: p.heroInk,
                muted: p.heroMuted,
                accent: p.accent,
                gold: IqraPageColors.goldNight,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(c, 'الحبات في الوعاء',
              'كل تسبيحة حبة ضوء تسقط في الوعاء، فترى الكمية ككتلة واحدة '
              'تكبر — عدّ يُرى من بعيد لا يُقرأ رقماً.'),
        ],
      );
    });
  });
}

// ------------------------------------------------------------------ painters

const int _count = 13;
const int _target = 33;

String _ar(int n) {
  final String d = n.toString();
  final StringBuffer b = StringBuffer();
  for (int i = 0; i < d.length; i++) {
    b.writeCharCode(0x0660 + (d.codeUnitAt(i) - 0x30));
  }
  return b.toString();
}

class _StrandLoopPainter extends CustomPainter {
  _StrandLoopPainter({
    required this.ink,
    required this.muted,
    required this.body,
    required this.rim,
    required this.gold,
  });
  final Color ink;
  final Color muted;
  final Color body;
  final Color rim;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width / 2, size.height * 0.44);
    const int n = 33;
    const int lit = 12;
    final List<Offset> pts = <Offset>[];
    final List<double> rad = <double>[];
    for (int i = 0; i < n; i++) {
      // A loop that hangs: narrow at the top where it is held, wide and low
      // at the bottom where it is nearest.
      final double t = i / n * 2 * math.pi;
      final double pinch = 0.55 + 0.45 * (1 - math.cos(t)) / 2;
      final double rx = size.width * 0.30 * pinch;
      final double ry = size.height * 0.30 * pinch;
      final Offset pt = Offset(
        c.dx + rx * math.sin(t),
        c.dy - ry * math.cos(t) * 0.55 + ry * 0.45,
      );
      pts.add(pt);
      rad.add(4.4 + 3.6 * (pt.dy - (c.dy - ry)) / (2 * ry + 1));
    }
    // The cord, drawn under the beads.
    final Path cord = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final Offset pt in pts.skip(1)) {
      cord.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(
      cord,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFF120C08),
    );
    // The strand's own shadow on the surface.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + size.height * 0.34),
        width: size.width * 0.62,
        height: size.height * 0.10,
      ),
      Paint()
        ..color = const Color(0xFF000000).withOpacity(0.40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    // Back to front: the lower beads are nearer, so they are drawn last.
    final List<int> order = List<int>.generate(n, (int i) => i)
      ..sort((int a, int b) => pts[a].dy.compareTo(pts[b].dy));
    for (final int i in order) {
      final double glow = i == lit ? 1.0 : (i == lit - 1 ? 0.35 : 0);
      _bead(canvas, pts[i], rad[i] * (i == lit ? 1.22 : 1.0),
          body: body, rim: rim, glow: glow);
    }
    // The tassel: three small beads and a cord end, below the loop.
    final Offset tail = Offset(c.dx, pts.map((Offset p) => p.dy).reduce(math.max) + 10);
    canvas.drawLine(
      Offset(c.dx, tail.dy - 12),
      tail + const Offset(0, 16),
      Paint()
        ..strokeWidth = 2
        ..color = const Color(0xFF120C08),
    );
    for (int i = 0; i < 3; i++) {
      _bead(canvas, tail + Offset((i - 1) * 7.0, 22.0 + i * 1.5), 3.4,
          body: body, rim: rim, glow: 0);
    }
    _countLabel(canvas, size, gold, muted);
  }

  void _bead(Canvas canvas, Offset c, double r,
      {required Color body, required Color rim, required double glow}) {
    // Local copy of the shared bead so the painters stay independent.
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
      c + Offset(r * 0.10, r * 0.55),
      r * 0.98,
      Paint()
        ..color = const Color(0xFF000000).withOpacity(0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.42),
    );
    final Rect box = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.52),
          radius: 1.15,
          colors: <Color>[
            Color.lerp(body, const Color(0xFFFFF3E0), 0.55)!,
            body,
            Color.lerp(body, const Color(0xFF000000), 0.62)!,
          ],
          stops: const <double>[0.0, 0.42, 1.0],
        ).createShader(box),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.90),
      math.pi * 0.10,
      math.pi * 0.85,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, r * 0.16)
        ..color = rim.withOpacity(0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
    canvas.drawCircle(
      c + Offset(-r * 0.34, -r * 0.42),
      r * 0.20,
      Paint()
        ..color = const Color(0xFFFFFFFF).withOpacity(0.85)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
  }

  void _countLabel(Canvas canvas, Size size, Color gold, Color muted) {
    final TextPainter n = TextPainter(
      text: TextSpan(
        text: _ar(_count),
        style: TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: gold,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    n.paint(canvas, Offset(size.width - 20 - n.width, 14));
    final TextPainter d = TextPainter(
      text: TextSpan(
        text: 'من ${_ar(_target)}',
        style: TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: 11,
          color: muted,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    d.paint(canvas, Offset(size.width - 20 - d.width, 14 + n.height + 2));
  }

  @override
  bool shouldRepaint(covariant _StrandLoopPainter old) => true;
}

class _StrandCoilPainter extends CustomPainter {
  _StrandCoilPainter({
    required this.ink,
    required this.muted,
    required this.body,
    required this.rim,
    required this.gold,
  });
  final Color ink;
  final Color muted;
  final Color body;
  final Color rim;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = Offset(size.width * 0.5, size.height * 0.52);
    const int n = 33;
    const int lit = 32;
    final List<Offset> pts = <Offset>[];
    final List<double> rad = <double>[];
    for (int i = 0; i < n; i++) {
      final double a = i * 0.62 + 1.2;
      final double rr = 10 + i * 2.55;
      // Slight squash so the coil lies on the surface instead of facing us.
      final Offset pt =
          Offset(c.dx + rr * math.cos(a) * 1.06, c.dy + rr * math.sin(a) * 0.62);
      pts.add(pt);
      rad.add(4.0 + 0.115 * rr);
    }
    // The coil's shadow, as one soft mass under it.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + size.height * 0.22),
        width: size.width * 0.70,
        height: size.height * 0.14,
      ),
      Paint()
        ..color = const Color(0xFF000000).withOpacity(0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    final Path cord = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final Offset pt in pts.skip(1)) {
      cord.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(
      cord,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xFF0A0D14),
    );
    for (int i = 0; i < n; i++) {
      _bead(canvas, pts[i], rad[i] * (i == lit ? 1.18 : 1.0),
          glow: i == lit ? 1.0 : (i == lit - 1 ? 0.3 : 0));
    }
    // The count, bottom-left, small: the shape is the counter.
    final TextPainter count = TextPainter(
      text: TextSpan(
        text: _ar(_count),
        style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: gold),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    count.paint(canvas, Offset(18, size.height - 18 - count.height));
    final TextPainter of = TextPainter(
      text: TextSpan(
        text: 'من ${_ar(_target)}',
        style:
            TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: 11, color: muted),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    of.paint(canvas, Offset(18 + count.width + 6, size.height - 18 - of.height + 4));
  }

  void _bead(Canvas canvas, Offset c, double r, {required double glow}) {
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
      c + Offset(r * 0.10, r * 0.55),
      r * 0.98,
      Paint()
        ..color = const Color(0xFF000000).withOpacity(0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.42),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.52),
          radius: 1.15,
          colors: <Color>[
            Color.lerp(body, const Color(0xFFFFF3E0), 0.60)!,
            body,
            Color.lerp(body, const Color(0xFF000000), 0.65)!,
          ],
          stops: const <double>[0.0, 0.42, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.90),
      math.pi * 0.10,
      math.pi * 0.85,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, r * 0.16)
        ..color = rim.withOpacity(0.50)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
    canvas.drawCircle(
      c + Offset(-r * 0.34, -r * 0.42),
      r * 0.20,
      Paint()
        ..color = const Color(0xFFFFFFFF).withOpacity(0.85)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
  }

  @override
  bool shouldRepaint(covariant _StrandCoilPainter old) => true;
}

class _StrandDrapePainter extends CustomPainter {
  _StrandDrapePainter({
    required this.ink,
    required this.muted,
    required this.body,
    required this.rim,
    required this.gold,
  });
  final Color ink;
  final Color muted;
  final Color body;
  final Color rim;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    const int n = 24;
    const int lit = 15;
    final List<Offset> pts = <Offset>[];
    final List<double> rad = <double>[];
    final Path spine = Path()
      ..moveTo(-8, size.height * 0.30)
      ..cubicTo(size.width * 0.30, size.height * 0.06, size.width * 0.62,
          size.height * 0.74, size.width + 8, size.height * 0.50);
    for (int i = 0; i < n; i++) {
      final double t = i / (n - 1);
      final ui.PathMetric m = spine.computeMetrics().first;
      final ui.Tangent? tan = m.getTangentForOffset(m.length * t);
      if (tan == null) continue;
      pts.add(tan.position);
      // Depth: the middle of the drape is nearest, the ends fall away.
      final double near = 1 - (2 * t - 1).abs();
      rad.add(4.2 + 4.4 * near);
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.80),
        width: size.width * 0.72,
        height: size.height * 0.10,
      ),
      Paint()
        ..color = const Color(0xFF000000).withOpacity(0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawPath(
      spine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF140D08),
    );
    // Motion: two ghosts behind the counted bead, so the eye reads a settle
    // rather than a snap.
    for (int g = 2; g >= 1; g--) {
      final int i = lit - g;
      if (i < 0) continue;
      canvas.drawCircle(
        pts[i],
        rad[i] * (1 + 0.06 * g),
        Paint()..color = const Color(0xFFFFFFFF).withOpacity(0.05 * (3 - g)),
      );
    }
    for (int i = 0; i < n; i++) {
      final double glow = i == lit ? 1.0 : (i == lit - 1 ? 0.30 : 0.0);
      _bead(canvas, pts[i] + (i == lit ? const Offset(0, -3) : Offset.zero),
          rad[i] * (i == lit ? 1.26 : 1.0), glow: glow);
    }
    final TextPainter n2 = TextPainter(
      text: TextSpan(
        text: _ar(_count),
        style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: gold),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    n2.paint(canvas, Offset(size.width - 20 - n2.width, 14));
  }

  void _bead(Canvas canvas, Offset c, double r, {required double glow}) {
    if (glow > 0) {
      canvas.drawCircle(
        c,
        r * 1.9,
        Paint()
          ..color = rim.withOpacity(0.32 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.2),
      );
    }
    canvas.drawCircle(
      c + Offset(r * 0.10, r * 0.60),
      r * 0.98,
      Paint()
        ..color = const Color(0xFF000000).withOpacity(0.58)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.42),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.52),
          radius: 1.15,
          colors: <Color>[
            Color.lerp(body, const Color(0xFFFFF3E0), 0.58)!,
            body,
            Color.lerp(body, const Color(0xFF000000), 0.64)!,
          ],
          stops: const <double>[0.0, 0.42, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.90),
      math.pi * 0.10,
      math.pi * 0.85,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, r * 0.16)
        ..color = rim.withOpacity(0.52)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
    canvas.drawCircle(
      c + Offset(-r * 0.34, -r * 0.42),
      r * 0.20,
      Paint()
        ..color = const Color(0xFFFFFFFF).withOpacity(0.85)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
  }

  @override
  bool shouldRepaint(covariant _StrandDrapePainter old) => true;
}

class _TallyPainter extends CustomPainter {
  _TallyPainter({required this.ink, required this.muted, required this.gold});
  final Color ink;
  final Color muted;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.0
      ..color = ink.withOpacity(0.92);
    final Paint goldStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.4
      ..color = gold;
    const double groupW = 92;
    const double groupGap = 18;
    double x = size.width - 26;
    final double top = size.height * 0.30;
    final double bottom = size.height * 0.72;
    int drawn = 0;
    for (int g = 0; g < 3; g++) {
      final int inGroup = math.min(5, _count - g * 5);
      if (inGroup <= 0) break;
      for (int k = 0; k < inGroup; k++) {
        final bool current = g * 5 + k == _count - 1;
        if (k < 4) {
          final double sx = x - k * 13.0;
          canvas.drawLine(
            Offset(sx, top + (k.isEven ? 1 : 3)),
            Offset(sx - 2.0, bottom - (k.isOdd ? 1 : 0)),
            current ? goldStroke : stroke,
          );
        } else {
          // The fifth stroke crosses the four.
          canvas.drawLine(
            Offset(x + 8, bottom - 6),
            Offset(x - 46, top + 8),
            current ? goldStroke : stroke,
          );
        }
        drawn++;
      }
      x -= groupW + groupGap;
    }
    final TextPainter n = TextPainter(
      text: TextSpan(
        text: _ar(_count),
        style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: gold),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    n.paint(canvas, Offset(20, size.height - 26 - n.height));
    final TextPainter d = TextPainter(
      text: TextSpan(
        text: 'من ${_ar(_target)}',
        style:
            TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: 11, color: muted),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    d.paint(canvas, Offset(20 + n.width + 6, size.height - 26 - d.height + 6));
  }

  @override
  bool shouldRepaint(covariant _TallyPainter old) => true;
}

class _PhraseFillPainter extends CustomPainter {
  _PhraseFillPainter({
    required this.ink,
    required this.muted,
    required this.gold,
    required this.accent,
  });
  final Color ink;
  final Color muted;
  final Color gold;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const String phrase = 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';
    final double frac = _count / _target;
    final int split = (phrase.length * frac).round().clamp(0, phrase.length);
    final TextPainter tp = TextPainter(
      text: TextSpan(children: <InlineSpan>[
        TextSpan(
          text: phrase.substring(0, split),
          style: TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 26,
            height: 1.9,
            color: gold,
            fontWeight: FontWeight.w500,
          ),
        ),
        TextSpan(
          text: phrase.substring(split),
          style: TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 26,
            height: 1.9,
            color: muted.withOpacity(0.75),
            fontWeight: FontWeight.w500,
          ),
        ),
      ]),
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: size.width - 40);
    tp.paint(canvas, Offset((size.width - tp.width) / 2, size.height * 0.20));
    // A hairline under the phrase that grows with the count.
    final double y = size.height * 0.20 + tp.height + 10;
    canvas.drawLine(
      Offset(size.width * 0.18, y),
      Offset(size.width * 0.82, y),
      Paint()
        ..strokeWidth = 1
        ..color = muted.withOpacity(0.30),
    );
    canvas.drawLine(
      Offset(size.width * 0.18, y),
      Offset(size.width * 0.18 + (size.width * 0.64) * frac, y),
      Paint()
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = accent,
    );
    final TextPainter n = TextPainter(
      text: TextSpan(
        text: '${_ar(_count)} / ${_ar(_target)}',
        style: TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 13,
            color: muted),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    n.paint(canvas, Offset((size.width - n.width) / 2, y + 12));
  }

  @override
  bool shouldRepaint(covariant _PhraseFillPainter old) => true;
}

class _JarPainter extends CustomPainter {
  _JarPainter({
    required this.ink,
    required this.muted,
    required this.accent,
    required this.gold,
  });
  final Color ink;
  final Color muted;
  final Color accent;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width * 0.42;
    final double h = size.height * 0.62;
    final Rect body = Rect.fromLTWH((size.width - w) / 2, size.height * 0.24, w, h);
    final RRect jar = RRect.fromRectAndCorners(
      body,
      topLeft: const Radius.circular(26),
      topRight: const Radius.circular(26),
      bottomLeft: const Radius.circular(34),
      bottomRight: const Radius.circular(34),
    );
    // The glass.
    canvas.drawRRect(
      jar,
      Paint()..color = const Color(0xFFFFFFFF).withOpacity(0.04),
    );
    canvas.drawRRect(
      jar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = muted.withOpacity(0.55),
    );
    // The neck.
    final Rect neck = Rect.fromCenter(
      center: Offset(size.width / 2, body.top - 12),
      width: w * 0.42,
      height: 24,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(neck, const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = muted.withOpacity(0.55),
    );
    // The grains: one per count, settled at the bottom.
    final int grains = _count;
    final math.Random rnd = math.Random(7);
    canvas.save();
    canvas.clipRRect(jar);
    for (int i = 0; i < grains; i++) {
      final int row = i ~/ 5;
      final double y = body.bottom - 12 - row * 13.0;
      final double x = body.left + 14 + (i % 5) * (w - 28) / 4.0 +
          (rnd.nextDouble() - 0.5) * 6;
      canvas.drawCircle(
        Offset(x, y + (rnd.nextDouble() - 0.5) * 4),
        3.1,
        Paint()
          ..color = accent.withOpacity(0.55 + 0.35 * rnd.nextDouble())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
      );
    }
    canvas.restore();
    final TextPainter n = TextPainter(
      text: TextSpan(
        text: _ar(_count),
        style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: gold),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    n.paint(canvas, Offset((size.width - n.width) / 2, body.top - 56));
  }

  @override
  bool shouldRepaint(covariant _JarPainter old) => true;
}
