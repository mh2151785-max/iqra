// Five new treatments of the prayer card, none of them a restyled version of
// the four that were rejected: an axis, a sky, a queue, a sentence, a vessel.
// Every number is computed from PrayerService at one pinned moment.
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
  String clockOf(DateTime t) =>
      fmtTime(t, latin: Settings.instance.latinDigits);
  String nextName() => ps.next().slot.ar;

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

  TextStyle ink(BuildContext c, double s, {FontWeight? w}) => TextStyle(
      fontFamily: 'IBMPlexSansArabic', fontSize: s, fontWeight: w,
      color: c.midad.heroInk);
  TextStyle muted(BuildContext c, double s) => TextStyle(
      fontFamily: 'IBMPlexSansArabic', fontSize: s, color: c.midad.heroMuted);

  Widget caption(BuildContext c, String title, String note) => Padding(
        padding: const EdgeInsets.only(top: IqraSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title,
                style: Theme.of(c).textTheme.titleSmall
                    ?.copyWith(color: c.midad.heroInk)),
            const SizedBox(height: 2),
            Text(note,
                style: Theme.of(c).textTheme.bodySmall?.copyWith(
                    color: c.midad.heroMuted, height: 1.5)),
          ],
        ),
      );

  testWidgets('card 1: the day as a line', (WidgetTester tester) async {
    await frame(tester, 'countdown-1-axis', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(nextName(), style: ink(c, 17, w: FontWeight.w600)),
                    const SizedBox(width: 8),
                    Text(clockOf(ps.next().at), style: muted(c, 13)),
                    const Spacer(),
                    Text('باقي ${rem()}',
                        style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 13,
                            color: p.heroProgress)),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: CustomPaint(
                    painter: _AxisPainter(
                      now: ps.now,
                      slots: <PrayerSlot>[
                        PrayerSlot.fajr,
                        PrayerSlot.dhuhr,
                        PrayerSlot.asr,
                        PrayerSlot.maghrib,
                        PrayerSlot.isha,
                      ],
                      times: <DateTime>[
                        ps.next().at,
                        ps.today[PrayerSlot.dhuhr]!,
                        ps.today[PrayerSlot.asr]!,
                        ps.today[PrayerSlot.maghrib]!,
                        ps.today[PrayerSlot.isha]!,
                      ],
                      ink: p.heroInk,
                      muted: p.heroMuted,
                      accent: p.heroProgress,
                      track: p.heroTrack,
                      next: 0,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
          caption(c, 'اليوم كخطّ',
              'الصلوات الخمس على خطّ واحد والآن علامة عليه، فالبطاقة تجيب '
              '«أين أنا من يومي» لا «كم بقي» فقط.'),
        ],
      );
    });
  });

  testWidgets('card 2: the sky', (WidgetTester tester) async {
    await frame(tester, 'countdown-2-sky', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            CustomPaint(
              painter: _SkyPainter(
                progress: ps.progress(),
                name: nextName(),
                clock: clockOf(ps.next().at),
                remaining: rem(),
                ink: p.heroInk,
                muted: p.heroMuted,
                accent: p.heroProgress,
                track: p.heroTrack,
                card: p.heroFill,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          caption(c, 'قوس الليل',
              'الليل قوس من العشاء إلى الفجر، والهلال موضعك عليه الآن: '
              'الوقت مسافة تُرى لا رقم يُقرأ.'),
        ],
      );
    });
  });

  testWidgets('card 3: the queue', (WidgetTester tester) async {
    await frame(tester, 'countdown-3-queue', (BuildContext c) {
      final IqraPalette p = c.midad;
      final ({PrayerSlot slot, DateTime at, bool tomorrow}) n = ps.next();
      final List<({PrayerSlot slot, DateTime at})> rows =
          <({PrayerSlot slot, DateTime at})>[
        (slot: n.slot, at: n.at),
        (slot: PrayerSlot.dhuhr, at: ps.today[PrayerSlot.dhuhr]!),
        (slot: PrayerSlot.asr, at: ps.today[PrayerSlot.asr]!),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            height: 186,
            Column(
              children: <Widget>[
                for (int i = 0; i < rows.length; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i == rows.length - 1 ? 0 : 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: i == 0 ? p.surfaceRaised : Colors.transparent,
                        borderRadius: BorderRadius.circular(IqraRadius.rMd),
                      ),
                      child: Row(
                        children: <Widget>[
                          Text(rows[i].slot.ar,
                              style: i == 0
                                  ? ink(c, 15, w: FontWeight.w600)
                                  : muted(c, 14)),
                          const SizedBox(width: 10),
                          Text(clockOf(rows[i].at),
                              style: i == 0 ? ink(c, 14) : muted(c, 13)),
                          const Spacer(),
                          if (i == 0)
                            Text('باقي ${rem()}',
                                style: TextStyle(
                                    fontFamily: 'IBMPlexSansArabic',
                                    fontSize: 13,
                                    color: p.heroProgress))
                          else
                            Icon(Icons.chevron_left,
                                size: 16, color: p.heroMuted),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          caption(c, 'الطابور',
              'ثلاث صلوات قادمة كصفوف، أولها مرفوع وعليه الوقت الباقي: '
              'البطاقة قائمة لا رقم، ويُقرأ منها ما بعد التالية أيضاً.'),
        ],
      );
    });
  });

  testWidgets('card 4: the sentence', (WidgetTester tester) async {
    await frame(tester, 'countdown-4-sentence', (BuildContext c) {
      final IqraPalette p = c.midad;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          card(
            c,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text.rich(
                  TextSpan(children: <InlineSpan>[
                    TextSpan(text: nextName(), style: ink(c, 24, w: FontWeight.w700)),
                    TextSpan(text: ' بعد ', style: ink(c, 20)),
                    TextSpan(
                        text: rem(),
                        style: TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 20,
                            color: p.heroProgress)),
                  ]),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 10),
                Container(height: 1, color: p.heroTrack),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Text('أذان ${clockOf(ps.next().at)}', style: muted(c, 13)),
                    const Spacer(),
                    Text(ps.next().tomorrow ? 'غداً' : 'اليوم',
                        style: muted(c, 12)),
                  ],
                ),
              ],
            ),
          ),
          caption(c, 'جملة',
              'البطاقة تقول الجملة كما يقولها إنسان: «الفجر بعد ٥:٥٦». '
              'لا رقم بطل ولا إطار: الكلام نفسه هو الشكل.'),
        ],
      );
    });
  });

  testWidgets('card 5: the vessel', (WidgetTester tester) async {
    await frame(tester, 'countdown-5-vessel', (BuildContext c) {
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
                      Text(nextName(), style: ink(c, 26, w: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text('أذان ${clockOf(ps.next().at)}', style: muted(c, 13)),
                      const SizedBox(height: 8),
                      Text('باقي ${rem()}',
                          style: TextStyle(
                              fontFamily: 'IBMPlexSansArabic',
                              fontSize: 13,
                              color: p.heroProgress)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 44,
                  height: 130,
                  child: CustomPaint(
                    painter: _VesselPainter(
                      fill: 1 - ps.progress(),
                      track: p.heroTrack,
                      liquid: p.heroProgress,
                      ink: p.heroInk,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
          caption(c, 'الإناء',
              'الماء الباقي هو الوقت الباقي: عمود ينزل كلما اقترب الأذان، '
              'والمستوى نفسه هو العدّاد. الشكل وعاء لا شريط تقدّم.'),
        ],
      );
    });
  });
}

class _AxisPainter extends CustomPainter {
  _AxisPainter({
    required this.now,
    required this.slots,
    required this.times,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.track,
    required this.next,
  });
  final DateTime now;
  final List<PrayerSlot> slots;
  final List<DateTime> times;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color track;
  final int next;

  @override
  void paint(Canvas canvas, Size size) {
    final double y = size.height * 0.46;
    final double step = size.width / (slots.length);
    canvas.drawLine(
      Offset(step * 0.5, y),
      Offset(size.width - step * 0.5, y),
      Paint()
        ..strokeWidth = 2
        ..color = track,
    );
    for (int i = 0; i < slots.length; i++) {
      final double x = size.width - step * (i + 0.5);
      final bool isNext = i == next;
      final bool past = i < next;
      canvas.drawCircle(
        Offset(x, y),
        isNext ? 6.5 : 3.5,
        Paint()
          ..color = isNext
              ? accent
              : (past ? accent.withOpacity(0.55) : track),
      );
      if (isNext) {
        canvas.drawCircle(
          Offset(x, y),
          12,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = accent.withOpacity(0.45),
        );
      }
      final TextPainter t = TextPainter(
        text: TextSpan(
          text: slots[i].ar,
          style: TextStyle(
              fontFamily: 'IBMPlexSansArabic',
              fontSize: 9.5,
              color: isNext ? ink : muted),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      t.paint(canvas, Offset(x - t.width / 2, y + 12));
    }
  }

  @override
  bool shouldRepaint(covariant _AxisPainter old) => true;
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required this.progress,
    required this.name,
    required this.clock,
    required this.remaining,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.track,
    required this.card,
  });
  final double progress;
  final String name;
  final String clock;
  final String remaining;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color track;
  final Color card;

  @override
  void paint(Canvas canvas, Size size) {
    final double horizon = size.height * 0.80;
    final Rect arc = Rect.fromLTRB(
        size.width * 0.06, size.height * 0.10, size.width * 0.94, horizon * 1.55);
    canvas.drawArc(
      arc,
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = track,
    );
    canvas.drawLine(
      Offset(0, horizon),
      Offset(size.width, horizon),
      Paint()
        ..strokeWidth = 1
        ..color = track.withOpacity(0.8),
    );
    // The sun's place on its arc: the fraction of the window already gone.
    final double a = math.pi + math.pi * progress.clamp(0.0, 1.0);
    final Offset centre = arc.center;
    final Offset now2 = Offset(
      centre.dx + (arc.width / 2) * math.cos(a),
      centre.dy + (arc.height / 2) * math.sin(a),
    );
    final Offset sun = now2;
    canvas.drawCircle(
      sun,
      16,
      Paint()
        ..color = accent.withOpacity(0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    // A crescent, not a sun: at this hour the path to Fajr is the night's.
    canvas.drawCircle(sun, 7.2, Paint()..color = accent);
    canvas.drawCircle(sun + const Offset(3.4, -2.4), 6.2, Paint()..color = card);
    // The next prayer waits at the end of the arc.
    canvas.drawCircle(Offset(arc.right, horizon), 4, Paint()..color = ink);
    final TextPainter t = TextPainter(
      text: TextSpan(
        text: '$name $clock',
        style: TextStyle(fontFamily: 'IBMPlexSansArabic', fontSize: 11, color: ink),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    t.paint(canvas, Offset(arc.right - t.width, horizon - t.height - 8));
    final TextPainter r = TextPainter(
      text: TextSpan(
        text: 'باقي $remaining',
        style: TextStyle(
            fontFamily: 'IBMPlexSansArabic', fontSize: 12, color: muted),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    r.paint(canvas, Offset(sun.dx - r.width / 2, sun.dy + 14));
  }

  @override
  bool shouldRepaint(covariant _SkyPainter old) => true;
}

class _VesselPainter extends CustomPainter {
  _VesselPainter({
    required this.fill,
    required this.track,
    required this.liquid,
    required this.ink,
  });
  final double fill;
  final Color track;
  final Color liquid;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect body = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 6, size.width, size.height - 12),
      Radius.circular(size.width / 2),
    );
    canvas.drawRRect(body, Paint()..color = track.withOpacity(0.55));
    final double h = (size.height - 12) * fill.clamp(0.0, 1.0);
    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 6 - h, size.width, h),
      Paint()..color = liquid,
    );
    // A brighter surface on the liquid, so the level reads as a level.
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 6 - h, size.width, 3),
      Paint()..color = Colors.white.withOpacity(0.35),
    );
    canvas.restore();
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = ink.withOpacity(0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _VesselPainter old) => true;
}
