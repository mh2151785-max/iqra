// The page's own proportion, measured from the face and the print's lines.
//
// The owner's method: take the widest line of the whole mushaf, measure it at
// some size, measure fifteen lines' height at the same size, and divide. The
// page box is then that proportion - not the screen's - so the face can be as
// large as the width allows and the fifteen lines still fill the height.
//
// Run: flutter test test/_page_ratio_probe.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the widest printed line and the page proportion', () async {
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    final String raw =
        await rootBundle.loadString('assets/params/iqra-page-lines.json');
    final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;

    const double ref = 20;
    final TextStyle style = TextStyle(
      fontFamily: IqraFonts.mushaf,
      fontSize: ref,
      height: 1.9,
    );

    final List<double> widths = <double>[];
    double widest = 0;
    String widestLine = '';
    int widestPage = 0;
    int lineCount = 0;
    for (final MapEntry<String, dynamic> page in data.entries) {
      for (final dynamic line in page.value as List<dynamic>) {
        final List<String> parts = <String>[];
        for (final dynamic seg in line as List<dynamic>) {
          final List<dynamic> s = seg as List<dynamic>;
          if ((s[2] as int) == 1) {
            parts.add('﴿${s[0]}﴾');
          } else {
            final String t = s[1] as String;
            if (t.isNotEmpty) parts.add(t);
          }
        }
        final String text = parts.join(' ');
        if (text.isEmpty) continue;
        lineCount++;
        final TextPainter tp = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.rtl,
          strutStyle: StrutStyle(
            fontFamily: IqraFonts.mushaf,
            fontSize: ref,
            height: 1.9,
            forceStrutHeight: true,
          ),
        )..layout();
        widths.add(tp.width);
        if (tp.width > widest) {
          widest = tp.width;
          widestLine = text;
          widestPage = int.parse(page.key);
        }
        tp.dispose();
      }
    }

    // One line's height at the same size, from the face's own metrics.
    final TextPainter one = TextPainter(
      text: TextSpan(text: 'بِسْمِ ٱللَّهِ', style: style),
      textDirection: TextDirection.rtl,
      strutStyle: StrutStyle(
        fontFamily: IqraFonts.mushaf,
        fontSize: ref,
        height: 1.9,
        forceStrutHeight: true,
      ),
    )..layout();
    final double lineH = one.height;
    one.dispose();

    widths.sort();
    double pct(double q) => widths[(widths.length * q).clamp(0, widths.length - 1).toInt()];
    final double ratio = widest / (15 * lineH);
    // ignore: avoid_print
    print('WIDTHS p50=${pct(0.50).toStringAsFixed(1)} p90=${pct(0.90).toStringAsFixed(1)} '
        'p99=${pct(0.99).toStringAsFixed(1)} max=${widest.toStringAsFixed(1)}');
    // ignore: avoid_print
    print('RATIO_p50=${(pct(0.50) / (15 * lineH)).toStringAsFixed(5)} '
        'RATIO_p90=${(pct(0.90) / (15 * lineH)).toStringAsFixed(5)}');
    // ignore: avoid_print
    print('LINES=$lineCount REF=$ref WIDEST=${widest.toStringAsFixed(2)} '
        'LINE_H=${lineH.toStringAsFixed(2)} PAGE=${widestPage} '
        'RATIO=${ratio.toStringAsFixed(5)} '
        'LINE=${widestLine.substring(0, widestLine.length > 40 ? 40 : widestLine.length)}');

    // What that proportion means on the owner's own frame: the page's text
    // block there is 91.7% of the width and 98% of the height.
    // ignore: avoid_print
    print('CHECK old frame block ratio = '
        '${((0.917 * 588) / (0.98 * 1280)).toStringAsFixed(5)}');
    expect(widest, greaterThan(0));
    File('/tmp/page-ratio.txt')
        .writeAsStringSync('${ratio.toStringAsFixed(6)}\n');
  });
}
