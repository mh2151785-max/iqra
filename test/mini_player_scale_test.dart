// The compact bar at accessibility text scales. It must not clip either line:
// the reciter's name wraps and, above the arrangement threshold, the time block
// leaves the row so the name is not squeezed. These tests pin both sides of
// that threshold, because a breakpoint that moves quietly is a layout that
// degrades quietly.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/ui/player_page.dart';

/// One measured state of the bar.
class Bar {
  const Bar(this.height, this.nameLines, this.timeOnOwnRow, this.timeWidth);
  final double height;
  final int nameLines;
  final bool timeOnOwnRow;
  final double timeWidth;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> loadFont(String family, List<String> assets) async {
    final FontLoader l = FontLoader(family);
    for (final String a in assets) {
      l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
    }
    await l.load();
  }

  // The real faces, not the test fallback: the point of this test is how the
  // Arabic name measures, and the fallback font has different metrics.
  setUpAll(() async {
    await loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
    await icons.load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  // The longest name in the catalogue, on the page with the longest label.
  const String longName = 'محمد صديق المنشاوي';

  Future<Bar> measure(WidgetTester tester, double scale) async {
    tester.view.physicalSize = const Size(390 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final AudioService a = AudioService.instance;
    a.recitation = const Recitation(
        id: 9, name: longName, style: 'مرتل', base: 'test');
    a.surah = 2;
    a.surahName = 'البقرة';
    a.currentAyah = 255;
    a.timings = <AyahTiming>[const AyahTiming(255, 0, 49728)];
    a.debugSetPlaying(false);
    a.debugPosition(const Duration(milliseconds: 24774));
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
      ),
      home: Scaffold(
        backgroundColor: const Color(0xFFF2F3F8),
        body: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: MiniPlayer(onTap: () {}),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 120));
    final RenderParagraph name =
        tester.renderObject<RenderParagraph>(find.text(longName));
    final RenderParagraph time = tester
        .renderObject<RenderParagraph>(find.byKey(const ValueKey<String>('miniPlayerTime')));
    // No paragraph in the bar may be clipped at any scale.
    for (final RenderParagraph p
        in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
      expect(p.didExceedMaxLines, isFalse,
          reason: 'a line in the compact bar was clipped at scale $scale');
    }
    // Line count without RenderParagraph.computeLineMetrics (not exposed in
    // this Flutter version): the paragraph's height over one line's height,
    // measured with the same style and scaler.
    final TextStyle? nameStyle =
        tester.widget<Text>(find.text(longName)).style;
    final TextPainter tp = TextPainter(
      text: TextSpan(text: 'أ', style: nameStyle),
      textDirection: TextDirection.rtl,
      // The bar clamps its own text scaling, so the one-line reference has to
      // be measured at the same clamped scale or the ratio is meaningless.
      textScaler: TextScaler.linear(scale > 1.3 ? 1.3 : scale),
    )..layout();
    final int lines = (name.size.height / tp.height).round();
    final Rect nameRect = tester.getRect(find.text(longName));
    final Rect timeRect =
        tester.getRect(find.byKey(const ValueKey<String>('miniPlayerTime')));
    return Bar(
      tester.getSize(find.byType(MiniPlayer)).height,
      lines,
      timeRect.top >= nameRect.bottom - 1,
      timeRect.width,
    );
  }

  testWidgets('at 1.0 the bar is one compact row', (WidgetTester tester) async {
    final Bar b = await measure(tester, 1.0);
    // ignore: avoid_print
    print('BAR 1.00 h=${b.height.toStringAsFixed(1)} lines=${b.nameLines} '
        'stacked=${b.timeOnOwnRow} timeW=${b.timeWidth.toStringAsFixed(1)}');
    expect(b.height, lessThan(80));
    expect(b.nameLines, 1);
    expect(b.timeOnOwnRow, isFalse);
  });

  testWidgets('below the threshold the time block keeps its row',
      (WidgetTester tester) async {
    final Bar b = await measure(tester, 1.14);
    // ignore: avoid_print
    print('BAR 1.14 h=${b.height.toStringAsFixed(1)} lines=${b.nameLines} '
        'stacked=${b.timeOnOwnRow} timeW=${b.timeWidth.toStringAsFixed(1)}');
    expect(b.timeOnOwnRow, isFalse);
    expect(b.nameLines, lessThanOrEqualTo(2));
  });

  testWidgets('at and above the threshold the time block gets its own row',
      (WidgetTester tester) async {
    final Bar b = await measure(tester, 1.16);
    // ignore: avoid_print
    print('BAR 1.16 h=${b.height.toStringAsFixed(1)} lines=${b.nameLines} '
        'stacked=${b.timeOnOwnRow} timeW=${b.timeWidth.toStringAsFixed(1)}');
    expect(b.timeOnOwnRow, isTrue,
        reason: 'the switch sits at ${IqraLayout.miniPlayerStackScale}');
    expect(b.nameLines, lessThanOrEqualTo(2));
  });

  testWidgets('at 1.3 the bar is stacked and still short',
      (WidgetTester tester) async {
    final Bar b = await measure(tester, 1.3);
    // ignore: avoid_print
    print('BAR 1.30 h=${b.height.toStringAsFixed(1)} lines=${b.nameLines} '
        'stacked=${b.timeOnOwnRow} timeW=${b.timeWidth.toStringAsFixed(1)}');
    expect(b.timeOnOwnRow, isTrue);
    expect(b.height, lessThan(160));
  });

  testWidgets('at 2.0 the name is two lines and the card is not a wall',
      (WidgetTester tester) async {
    final Bar b = await measure(tester, 2.0);
    // ignore: avoid_print
    print('BAR 2.00 h=${b.height.toStringAsFixed(1)} lines=${b.nameLines} '
        'stacked=${b.timeOnOwnRow} timeW=${b.timeWidth.toStringAsFixed(1)}');
    expect(b.nameLines, lessThanOrEqualTo(2));
    // 286 dp was the tall case this arrangement replaced.
    expect(b.height, lessThan(200));
    expect(b.height, greaterThan(80));
  });
}
