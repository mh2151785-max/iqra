// Three treatments of the launch screen, so the owner can pick by eye. The
// content is the shipped one - mark, «Iqra», hairline, vocalised basmala on the
// navy ground - and only the treatment changes.
//
// Candidates only: lib/ui/splash_page.dart is untouched until he chooses.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/splash_page.dart';
import 'package:iqra/ui/welcome_page.dart';

import 'support/run_dir.dart';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

Future<void> _ff(String fam, String path) async {
  final Uint8List b = File(path).readAsBytesSync();
  final FontLoader l = FontLoader(fam)
    ..addFont(Future<ByteData>.value(ByteData.view(b.buffer)));
  await l.load();
}

const Color _ground = IqraLightColors.ink;
const Color _gold = IqraPageColors.goldNight;
const Color _pale = IqraDarkColors.ink;

/// The stack itself, identical in all three: mark, wordmark, hairline, basmala.
///
/// [bareMark] draws the rosette without its arch. The master carries the arch
/// in #14172B, which is the flat ground of A and B, so there it is invisible
/// and the master is the right file; on C's lifted ground the same arch reads
/// as a dark plate behind the mark, so C takes the keyed-out copy.
Widget _stack({bool diamond = false, bool plainI = false, bool bareMark = false}) =>
    Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Image.asset(
          bareMark ? 'assets/brand/app_mark_gold.png' : 'assets/brand/app_icon.png',
          width: WelcomeMetrics.mark,
          height: WelcomeMetrics.mark,
          filterQuality: FilterQuality.medium,
        ),
        const SizedBox(height: IqraSpace.s2),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 1.5),
            child: plainI
                // A plain vertical stroke for the I, cap height, same weight as
                // the rest of the word: the face draws the capital I with
                // horizontal bars, and he does not want them.
                ? Text.rich(
                    TextSpan(
                      children: <InlineSpan>[
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: Container(
                            width: 3,
                            height: 24,
                            color: _gold,
                          ),
                        ),
                        const TextSpan(text: 'qra'),
                      ],
                    ),
                    style: IqraType.hero
                        .style(color: _gold, family: IqraFonts.ui)
                        .copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.5,
                        ),
                  )
                : Text(
                    SplashStyle.name,
                    style: IqraType.hero
                        .style(color: _gold, family: IqraFonts.ui)
                        .copyWith(
                          fontSize: 34,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.5,
                        ),
                  ),
          ),
        ),
        const SizedBox(height: IqraSpace.s7),
        SizedBox(
          width: WelcomeMetrics.divider,
          height: diamond ? 12 : 1,
          child: diamond
              ? CustomPaint(painter: _DiamondRule())
              : Container(height: 1, color: _gold.withAlpha(120)),
        ),
        const SizedBox(height: IqraSpace.s7),
        Text(
          SplashStyle.basmala,
          textDirection: TextDirection.rtl,
          style: IqraMushafText.xl.copyWith(color: _pale),
        ),
      ],
    );

class _DiamondRule extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double y = size.height / 2;
    final double mid = size.width / 2;
    final Paint line = Paint()
      ..color = _gold.withAlpha(120)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, y), Offset(mid - 8, y), line);
    canvas.drawLine(Offset(mid + 8, y), Offset(size.width, y), line);
    final Path d = Path()
      ..moveTo(mid, y - 4)
      ..lineTo(mid + 4, y)
      ..lineTo(mid, y + 4)
      ..lineTo(mid - 4, y)
      ..close();
    canvas.drawPath(d, Paint()..color = _gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// A. The frame: a gold hairline plate inset from the edges, with a corner
/// detail at each corner.
class _Framed extends StatelessWidget {
  const _Framed();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _ground,
        body: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: CustomPaint(painter: _PlatePainter()),
              ),
            ),
            Center(child: _stack(plainI: true)),
          ],
        ),
      );
}

class _PlatePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _gold.withAlpha(140);
    canvas.drawRect(Offset.zero & size, line);
    // A small diamond at each corner, sitting on the line.
    final Paint fill = Paint()..color = _gold;
    for (final Offset c in <Offset>[
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final Path d = Path()
        ..moveTo(c.dx, c.dy - 5)
        ..lineTo(c.dx + 5, c.dy)
        ..lineTo(c.dx, c.dy + 5)
        ..lineTo(c.dx - 5, c.dy)
        ..close();
      canvas.drawPath(d, fill);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// B. The watermark: the mark behind everything, huge and faint.
class _Watermark extends StatelessWidget {
  const _Watermark();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _ground,
        body: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            // Screen-blended against the ground first: the icon's own navy
            // plate then matches the ground exactly and vanishes, leaving only
            // the rosette to show through at low opacity. Without this the
            // plate reads as a dark square behind the word.
            Opacity(
              opacity: 0.08,
              child: Image.asset(
                'assets/brand/app_icon.png',
                width: 520,
                height: 520,
                color: _ground,
                colorBlendMode: BlendMode.screen,
                filterQuality: FilterQuality.medium,
              ),
            ),
            Center(child: _stack(plainI: true)),
          ],
        ),
      );
}

/// C. The light: a radial lift behind the mark, and a diamond on the rule.
class _Lit extends StatelessWidget {
  const _Lit();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              radius: 0.75,
              colors: <Color>[Color(0xFF232A4E), _ground],
            ),
          ),
          child: Center(child: _stack(diamond: true, plainI: true, bareMark: true)),
        ),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _f('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _ff('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  for (final (String tag, Widget w) in <(String, Widget)>[
    ('splash-a-frame', const _Framed()),
    ('splash-b-watermark', const _Watermark()),
    ('splash-c-light', const _Lit()),
  ]) {
    testWidgets(tag, (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 16 * 2);
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: w,
        ),
      ));
      await tester.pump();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pumpAndSettle();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)));
      await tester.pump();
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image img = await b.toImage(pixelRatio: 2);
        final ByteData? png =
            await img.toByteData(format: ui.ImageByteFormat.png);
        File(runFile('$tag.png')).writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
