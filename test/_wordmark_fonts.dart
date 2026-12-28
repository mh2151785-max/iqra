// The wordmark in three real Latin faces, on C's design unchanged.
//
// He rejected the drawn capital I: a bar glued to «qra» has no sidebearing, so
// it sat against the q, and the face behind the rest of the word was not to his
// taste either. Here the whole word is set in a real font and every gap is the
// font's own advance width - no drawn glyph, no manual kerning.
//
// Candidates only: lib/ui/splash_page.dart and test/_splash_candidates.dart are
// untouched until he picks one.
import 'dart:io';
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

Future<void> _font(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _fontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

const Color _ground = IqraLightColors.ink;
const Color _gold = IqraPageColors.goldNight;
const Color _pale = IqraDarkColors.ink;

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

/// One candidate: C's frame with the wordmark set in [family].
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.family, required this.weight});

  final String family;
  final double weight;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              radius: 0.75,
              colors: <Color>[Color(0xFF232A4E), _ground],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Image.asset(
                  'assets/brand/app_mark_gold.png',
                  width: WelcomeMetrics.mark,
                  height: WelcomeMetrics.mark,
                  filterQuality: FilterQuality.medium,
                ),
                const SizedBox(height: IqraSpace.s2),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 1.5),
                    child: Text(
                      SplashStyle.name,
                      style: IqraType.hero
                          .style(color: _gold, family: family)
                          .copyWith(
                            fontSize: 34,
                            fontWeight: FontWeight.values[(weight ~/ 100) - 1],
                            fontVariations: <FontVariation>[
                              FontVariation('wght', weight),
                            ],
                            letterSpacing: 1.5,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: IqraSpace.s7),
                SizedBox(
                  width: WelcomeMetrics.divider,
                  height: 12,
                  child: CustomPaint(painter: _DiamondRule()),
                ),
                const SizedBox(height: IqraSpace.s7),
                Text(
                  SplashStyle.basmala,
                  textDirection: TextDirection.rtl,
                  style: IqraMushafText.xl.copyWith(color: _pale),
                ),
              ],
            ),
          ),
        ),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The face as published: Marcellus has one weight, the other two are
  // variable. Cormorant's default instance is Light 300, which at 34 on navy
  // reads thin, so it is set at 500; Jost is set at its own regular.
  const List<(String, String, double)> faces = <(String, String, double)>[
    ('marcellus', 'Marcellus', 400),
    ('cormorant', 'Cormorant Garamond', 500),
    ('jost', 'Jost', 400),
  ];

  setUpAll(() async {
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    for (final (String tag, String family, double _) in faces) {
      await _font(family, <String>['assets/wordmark/$tag.ttf']);
    }
    await _fontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  for (final (String tag, String family, double weight) in faces) {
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
          home: _Wordmark(family: family, weight: weight),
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
        File(runFile('wordmark-$tag.png')).writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
