// Three forms for the ring itself. The card is the live 1.3.17 card, copied
// structure for structure; only the ring's own form changes. Every frame also
// proves the copy: the text rects are asserted equal to the real PrayerHero's.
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
import 'package:iqra/ui/widgets.dart' show PrayerHero;

Future<void> _font(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

enum RingForm { live, taper, segments, doubleRing }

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

  final PrayerService ps = PrayerService.instance;
  String rem() => fmtRemaining(ps.remaining());
  String clock() => fmtTime(ps.next().at, latin: Settings.instance.latinDigits);
  String name() => ps.next().slot.ar;

  /// The live card's own structure, copied from PrayerHero so the ring is the
  /// only thing that can differ.
  Widget card(BuildContext c, RingForm form) {
    final IqraPalette p = c.midad;
    final TextTheme t = Theme.of(c).textTheme;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(0.6, -1),
          end: const Alignment(-0.4, 1),
          colors: <Color>[
            Color.lerp(p.heroFill, Colors.white, 0.08)!,
            Color.lerp(p.heroFill, Colors.black, 0.18)!,
          ],
        ),
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: 18, vertical: IqraSpace.s5),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('فجر الغد',
                      style: t.bodySmall?.copyWith(color: p.heroMuted)),
                  const SizedBox(height: 2),
                  Text(name(),
                      style: t.displayMedium?.copyWith(color: p.heroInk)),
                  const SizedBox(height: 2),
                  Text(clock(),
                      style: tabular(
                          t.headlineMedium!.copyWith(color: p.heroInk))),
                  const SizedBox(height: 6),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _RingBox(form: form, text: rem(), progress: ps.progress()),
          ],
        ),
      ),
    );
  }

  Future<void> frame(
    WidgetTester tester,
    String name,
    Widget child,
  ) async {
    tester.view.physicalSize = const Size(1080, 1200);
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
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
            children: <Widget>[const SizedBox(height: 14), child],
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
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

  /// The three texts the card carries, so a copy can be compared to the real
  /// card without eyeballing it.
  Map<String, Rect> textRects(WidgetTester tester) {
    final Map<String, Rect> out = <String, Rect>{};
    for (final String s in <String>['فجر الغد', name(), clock()]) {
      final Finder f = find.text(s);
      out[s] = tester.getRect(f.first);
    }
    return out;
  }

  testWidgets('reference: the live card', (WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await frame(
      tester,
      'ring-ref',
      PrayerHero(
        label: 'فجر الغد',
        name: name(),
        timeText: clock(),
        progress: ps.progress(),
        ringText: rem(),
      ),
    );
    final Map<String, Rect> live = textRects(tester);
    print('REF ${live.entries.map((MapEntry<String, Rect> e) => '${e.key}@${e.value}').join(' | ')}');
  });

  for (final (RingForm form, String file, String letter, String title, String note)
      in <(RingForm, String, String, String, String)>[
    (RingForm.taper, 'ring-2-taper', '٢', 'رأس متوهّج برأس مدبّب',
        'القوس رفيع عند ذيله ويتضخّم إلى رأس مستدير يحمل الضوء عند نهاية التقدّم، '
            'فالاتجاه يُقرأ من الشكل وحده. بلا علامة اثني عشر: الذيل الرفيع هو البداية.'),
    (RingForm.segments, 'ring-3-segments', '٣', 'حلقة مقسّمة إلى حبّات',
        'اثنتا عشرة قطعة بفواصل صغيرة تنطفئ واحدة واحدة كلما انقضى الوقت. '
            'اثنتا عشرة لأن القطعة تبقى ١٣ نقطة من الحبر عند قطر الحلقة الحالي، '
            'وهو أقصر طول يُقرأ قطعة لا نقطة.'),
    (RingForm.doubleRing, 'ring-4-double', '٤', 'حلقتان',
        'مسار خارجي رفيع للنافذة كلها، وقوس داخلي أثخن لما انقضى، والفراغ بينهما '
            'هو ما يُقرأ. علامة اثني عشر باقية على المسار الخارجي.'),
  ]) {
    testWidgets('form $letter', (WidgetTester tester) async {
      // The real card first, for the comparison.
      await frame(
        tester,
        'ring-ref-$letter',
        PrayerHero(
          label: 'فجر الغد',
          name: name(),
          timeText: clock(),
          progress: ps.progress(),
          ringText: rem(),
        ),
      );
      final Map<String, Rect> live = textRects(tester);
      // Then the copy with only the ring's form changed.
      await frame(
        tester,
        file,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            card(tester.element(find.byType(Scaffold)), form),
            Padding(
              padding: const EdgeInsets.only(top: IqraSpace.s3),
              child: Builder(builder: (BuildContext c) {
                final TextTheme t = Theme.of(c).textTheme;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(children: <Widget>[
                      Text(letter,
                          style: t.labelLarge?.copyWith(
                              color: c.midad.accent,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Text(title,
                          style: t.titleSmall
                              ?.copyWith(color: c.midad.heroInk)),
                    ]),
                    const SizedBox(height: 2),
                    Text(note,
                        style: t.bodySmall?.copyWith(
                            color: c.midad.heroMuted, height: 1.5)),
                  ],
                );
              }),
            ),
          ],
        ),
      );
      final Map<String, Rect> copy = textRects(tester);
      for (final String k in live.keys) {
        expect(copy[k]!.topLeft.dx, closeTo(live[k]!.topLeft.dx, 0.01),
            reason: '$letter moved «$k» horizontally');
        expect(copy[k]!.topLeft.dy, closeTo(live[k]!.topLeft.dy, 0.01),
            reason: '$letter moved «$k» vertically');
        expect(copy[k]!.size, live[k]!.size,
            reason: '$letter resized «$k»');
      }
      print('COPY $letter identical to the live card: '
          '${live.keys.map((String k) => '$k ${copy[k]}').join(' | ')}');
    });
  }
}

/// The ring's box: 68 dp, exactly as the live one, with the number and
/// «متبقية» inside it at the live type sizes.
class _RingBox extends StatelessWidget {
  const _RingBox({required this.form, required this.text, required this.progress});
  final RingForm form;
  final String text;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    final TextTheme t = Theme.of(context).textTheme;
    return SizedBox(
      width: 68,
      height: 68,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (form == RingForm.live)
            SizedBox(
              width: 68,
              height: 68,
              child: CircularProgressIndicator(
                value: progress.clamp(0, 1),
                strokeWidth: 5,
                backgroundColor: p.heroTrack,
                valueColor: AlwaysStoppedAnimation<Color>(p.heroProgress),
              ),
            )
          else
            Positioned.fill(
              child: CustomPaint(
                painter: _FormPainter(
                  form: form,
                  progress: progress,
                  track: Color.alphaBlend(
                      p.heroInk.withOpacity(0.12), p.heroFill),
                  arc: p.heroProgress,
                  tick: p.heroMuted,
                ),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(text, style: tabular(t.titleSmall!.copyWith(color: p.heroInk))),
              Text('متبقية',
                  style: t.labelSmall?.copyWith(color: p.heroMuted, fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormPainter extends CustomPainter {
  _FormPainter({
    required this.form,
    required this.progress,
    required this.track,
    required this.arc,
    required this.tick,
  });
  final RingForm form;
  final double progress;
  final Color track;
  final Color arc;
  final Color tick;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset centre = Offset(size.width / 2, size.height / 2);
    final double elapsed = progress.clamp(0.0, 1.0);
    switch (form) {
      case RingForm.taper:
        // The whole window as a thin track, then the elapsed arc as a shape
        // that swells from a hair at its tail to a head at the progress end.
        final double r = 27.5;
        canvas.drawCircle(
          centre,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = track,
        );
        const int slices = 40;
        final double sweep = math.pi * 2 * elapsed;
        for (int i = 0; i < slices; i++) {
          final double t0 = -math.pi / 2 + sweep * (i / slices);
          final double t1 = -math.pi / 2 + sweep * ((i + 1.4) / slices);
          final double f = (i + 0.5) / slices;
          final double w = 1.2 + 4.6 * math.pow(f, 0.85).toDouble();
          canvas.drawArc(
            Rect.fromCircle(center: centre, radius: r),
            t0,
            t1 - t0,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = w
              ..strokeCap = StrokeCap.round
              ..color = arc,
          );
        }
        // The head, carrying the light.
        final double headA = -math.pi / 2 + sweep;
        final Offset head =
            centre + Offset(math.cos(headA) * r, math.sin(headA) * r);
        canvas.drawCircle(
          head,
          6.0,
          Paint()
            ..color = arc.withOpacity(0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
        canvas.drawCircle(head, 3.1, Paint()..color = const Color(0xFFFFF1E4));
      case RingForm.segments:
        // Twelve pieces with a gap between them; the lit ones are what is left.
        const int segments = 12;
        final int lit = (segments * (1 - elapsed)).round().clamp(0, segments);
        const double slot = math.pi * 2 / segments;
        const double gap = math.pi * 2 / segments * 0.20;
        for (int i = 0; i < segments; i++) {
          final double start = -math.pi / 2 + slot * i + gap / 2;
          final bool on = i < lit;
          canvas.drawArc(
            Rect.fromCircle(center: centre, radius: 28.0),
            start,
            slot - gap,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round
              ..color = on ? arc : track,
          );
        }
      case RingForm.doubleRing:
        // The outer ring is the window; the inner arc is what has passed. The
        // gap between them is the thing you read.
        canvas.drawCircle(
          centre,
          31.0,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = track,
        );
        canvas.drawArc(
          Rect.fromCircle(center: centre, radius: 24.0),
          -math.pi / 2,
          math.pi * 2 * elapsed,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.5
            ..strokeCap = StrokeCap.round
            ..color = arc,
        );
        canvas.drawLine(
          Offset(centre.dx, centre.dy - 31.0 - 3.0),
          Offset(centre.dx, centre.dy - 31.0 + 1.0),
          Paint()
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round
            ..color = tick,
        );
      case RingForm.live:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _FormPainter old) => true;
}
