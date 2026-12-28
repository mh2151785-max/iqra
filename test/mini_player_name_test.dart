// The bar's reciter name must be complete: every character laid out and painted
// inside the paragraph's own box, in order.
//
// Containment passed while his phone showed «شاري راشد العفاسي» - the «م» was
// gone. Containment cannot catch that: the paragraph that drops a glyph is still
// inside the card. The cause was the fit widget shrinking only down to its floor
// and then letting the paragraph clip; in an RTL line the clip lands on the
// right, which is where the name starts. So this asks the paragraph itself which
// glyphs it painted and where, at his device widths and every text scale, and
// fails when any of them is outside the box.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/ui/player_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

/// What one paragraph actually painted.
class Painted {
  const Painted(this.box, this.ink, this.missing, this.controls);
  final Size box;
  final Rect ink;
  final String missing;
  final String controls;

  @override
  String toString() => 'box=${box.width.toStringAsFixed(1)} '
      'ink=[${ink.left.toStringAsFixed(1)}..${ink.right.toStringAsFixed(1)}] '
      'missing=[$missing] controls=[$controls]';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String name = 'مشاري راشد العفاسي';

  setUpAll(() async {
    await _loadFont('IBMPlexSansArabic', <String>[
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

  Future<Painted> measure(WidgetTester tester, double width, double scale) async {
    tester.view.physicalSize = Size(width * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final AudioService a = AudioService.instance;
    a.recitation = const Recitation(id: 1, name: name, style: 'مرتل', base: 'x');
    a.surah = 24;
    a.surahName = 'النور';
    a.currentAyah = 25;
    a.timings = <AyahTiming>[const AyahTiming(25, 0, 30000)];
    a.debugSetPlaying(false);
    a.debugPosition(const Duration(milliseconds: 12000));

    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: w ?? const SizedBox.shrink(),
      ),
      home: Scaffold(
        body: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(children: <Widget>[
            const Spacer(),
            // The strip exactly as the reader builds it: the two turn buttons
            // on either side and the bar between them, over a 64 dp floor.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    IqraSpace.s1, IqraSpace.s0, IqraSpace.s1, IqraSpace.s2h),
                child: Row(children: <Widget>[
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                        minWidth: IqraSpace.s9, minHeight: IqraSpace.s9),
                    onPressed: () {},
                    icon: const Icon(Icons.chevron_right),
                  ),
                  Expanded(child: MiniPlayer(onTap: () {})),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                        minWidth: IqraSpace.s9, minHeight: IqraSpace.s9),
                    onPressed: () {},
                    icon: const Icon(Icons.chevron_left),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 120));

    final RenderParagraph rp =
        tester.renderObject<RenderParagraph>(find.text(name));
    Rect boxesFor(int a, int b) {
      final List<TextBox> bs =
          rp.getBoxesForSelection(TextSelection(baseOffset: a, extentOffset: b));
      if (bs.isEmpty) return Rect.zero;
      Rect r = bs.first.toRect();
      for (final TextBox tb in bs.skip(1)) {
        r = r.expandToInclude(tb.toRect());
      }
      return r;
    }

    final StringBuffer missing = StringBuffer();
    Rect ink = Rect.zero;
    bool first = true;
    for (int i = 0; i < name.length; i++) {
      final Rect r = boxesFor(i, i + 1);
      if (r.isEmpty) {
        missing.write('${name[i]}@$i ');
        continue;
      }
      ink = first ? r : ink.expandToInclude(r);
      first = false;
    }
    final String controls = <String>[
      if (find.byIcon(Icons.pause).evaluate().isNotEmpty ||
          find.byIcon(Icons.play_arrow).evaluate().isNotEmpty)
        'play',
      if (find.byIcon(Icons.skip_previous).evaluate().isNotEmpty ||
          find.byIcon(Icons.skip_next).evaluate().isNotEmpty)
        'skips',
      if (find.byKey(const ValueKey<String>('miniPlayerTime')).evaluate().isNotEmpty)
        'time',
    ].join('+');
    return Painted(rp.size, ink, missing.toString().trim(), controls);
  }

  testWidgets('every character of the reciter name is painted inside its box',
      (WidgetTester tester) async {
    for (final double width in <double>[320, 360, 390, 411, 430]) {
      for (final double scale in <double>[1.0, 1.3, 1.6, 2.0, 2.5, 3.0]) {
        final Painted p = await measure(tester, width, scale);
        // ignore: avoid_print
        print('NAME w=$width scale=$scale $p');
        expect(p.missing, isEmpty,
            reason: 'w=$width scale=$scale: characters with no painted box: '
                '${p.missing}');
        expect(p.ink.left, greaterThanOrEqualTo(-0.5),
            reason: 'w=$width scale=$scale: the name is painted '
                '${(-p.ink.left).toStringAsFixed(1)} px left of its box');
        expect(p.ink.right, lessThanOrEqualTo(p.box.width + 0.5),
            reason: 'w=$width scale=$scale: the name is painted '
                '${(p.ink.right - p.box.width).toStringAsFixed(1)} px right of '
                'its box');
      }
    }
  });
}
