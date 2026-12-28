// The existing ring, improved in execution only: rounded caps, a track lifted
// off the card colour, a tick at twelve, and the remaining time as the largest
// element. Three variants differing only in how loudly the number leads.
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

import 'package:iqra/core/format.dart';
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
    PrayerService.clock = () => DateTime(2026, 12, 26, 23, 21);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 23, 21));
    PrayerService.instance.compute();
  });

  Future<void> frame(
    WidgetTester tester,
    String name,
    Widget Function(BuildContext) build,
  ) async {
    tester.view.physicalSize = const Size(1080, 1400);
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

  final PrayerService ps = PrayerService.instance;
  String rem() => fmtRemaining(ps.remaining());
  String clock() => fmtTime(ps.next().at, latin: Settings.instance.latinDigits);
  String name() => ps.next().slot.ar;

  TextStyle ink(BuildContext c, double s, {FontWeight? w, Color? colour}) =>
      TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          fontSize: s,
          fontWeight: w,
          color: colour ?? c.midad.heroInk);
  TextStyle muted(BuildContext c, double s) => TextStyle(
      fontFamily: 'IBMPlexSansArabic', fontSize: s, color: c.midad.heroMuted);

  Widget card(BuildContext c, Widget child, {double height = 168}) {
    final IqraPalette p = c.midad;
    return Container(
      height: height,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.heroFill,
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
      ),
      child: child,
    );
  }

  Widget caption(BuildContext c, String letter, String title, String note) =>
      Padding(
        padding: const EdgeInsets.only(top: IqraSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(children: <Widget>[
              Text(letter,
                  style: Theme.of(c).textTheme.labelLarge?.copyWith(
                      color: c.midad.accent, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Text(title,
                  style: Theme.of(c).textTheme.titleSmall
                      ?.copyWith(color: c.midad.heroInk)),
            ]),
            const SizedBox(height: 2),
            Text(note,
                style: Theme.of(c).textTheme.bodySmall?.copyWith(
                    color: c.midad.heroMuted, height: 1.5)),
          ],
        ),
      );

  testWidgets('ring A', (WidgetTester tester) async {
    await frame(tester, 'ring-a', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            Center(
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: CustomPaint(
                      painter: _RingPainter(
                        progress: ps.progress(),
                        track: Color.alphaBlend(
                            p.heroInk.withOpacity(0.12), p.heroFill),
                        arc: p.heroProgress,
                        tick: p.heroMuted,
                        stroke: 3.0,
                        quiet: true,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text('باقي', style: muted(c, 11)),
                      Text(rem(), style: ink(c, 46, w: FontWeight.w700)),
                      Text('${name()} · ${clock()}', style: muted(c, 12)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          caption(c, 'أ', 'الرقم هو البطل، والحلقة خلفه',
              'الحلقة رفيعة وهادئة خلف الرقم، والرقم أكبر عنصر في البطاقة.'),
        ],
      );
    });
  });

  testWidgets('ring B', (WidgetTester tester) async {
    await frame(tester, 'ring-b', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            Row(
              children: <Widget>[
                SizedBox(
                  width: 116,
                  height: 116,
                  child: CustomPaint(
                    painter: _RingPainter(
                      progress: ps.progress(),
                      track:
                          Color.alphaBlend(p.heroInk.withOpacity(0.12), p.heroFill),
                      arc: p.heroProgress,
                      tick: p.heroMuted,
                      stroke: 7.0,
                      quiet: false,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(rem(), style: ink(c, 34, w: FontWeight.w700)),
                          Text('متبقية', style: muted(c, 10)),
                        ],
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text('فجر الغد', style: muted(c, 12)),
                    Text(name(), style: ink(c, 24, w: FontWeight.w700)),
                    Text(clock(), style: ink(c, 14)),
                  ],
                ),
              ],
            ),
          ),
          caption(c, 'ب', 'الحلقة تحمل الرقم',
              'الحلقة بحجم حقيقي والرقم يكبرها فتقود من داخل الحلقة، '
              'واسم الصلاة إلى جانبها.'),
        ],
      );
    });
  });

  testWidgets('ring C', (WidgetTester tester) async {
    await frame(tester, 'ring-c', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(rem(), style: ink(c, 52, w: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('باقية على ${name()} · ${clock()}',
                          style: muted(c, 13)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: CustomPaint(
                    painter: _RingPainter(
                      progress: ps.progress(),
                      track:
                          Color.alphaBlend(p.heroInk.withOpacity(0.12), p.heroFill),
                      arc: p.heroProgress,
                      tick: p.heroMuted,
                      stroke: 4.0,
                      quiet: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
          caption(c, 'ج', 'الرقم هو البطاقة، والحلقة علامة صغيرة',
              'الرقم يملأ البطاقة والحلقة تصغُر إلى علامة إلى جانبه '
              'تقول كم مضى من النافذة.'),
        ],
      );
    });
  });
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.arc,
    required this.tick,
    required this.stroke,
    required this.quiet,
  });
  final double progress;
  final Color track;
  final Color arc;
  final Color tick;
  final double stroke;
  final bool quiet;

  @override
  void paint(Canvas canvas, Size size) {
    final double r = math.min(size.width, size.height) / 2 - stroke / 2;
    final Rect box = Rect.fromCircle(
        center: Offset(size.width / 2, size.height / 2), radius: r);
    // The track, one step off the card colour so the split reads at a glance.
    canvas.drawArc(
      box,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = track,
    );
    // The elapsed part, with rounded ends: no cut caps anywhere.
    canvas.drawArc(
      box,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = quiet ? arc.withOpacity(0.55) : arc,
    );
    // A thin tick at twelve, so the arc's start is legible.
    final double tickLen = math.max(4.0, stroke * 0.9);
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2 - r - tickLen),
      Offset(size.width / 2, size.height / 2 - r + tickLen * 0.2),
      Paint()
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..color = tick,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => true;
}
