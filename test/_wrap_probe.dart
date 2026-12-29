// Does the original app's own text, wrapped at the original app's own face,
// fill the page the way its frame does? No line data anywhere: the old app has
// none, it wraps.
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
  test('wrap the original text at the original face', () async {
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    final Map<String, dynamic> data =
        jsonDecode(File('/tmp/pagetext.json').readAsStringSync())
            as Map<String, dynamic>;
    const double width = 357; // 390 dp less the reader's 4.2% side margins
    for (final double face in <double>[16.0, 17.0, 18.0, 19.0, 20.0]) {
      final List<String> out = <String>[];
      for (final String pg in <String>['1', '26', '30', '300', '565', '585', '604']) {
        final List<dynamic> ayahs =
            (data[pg]['ayahs'] as List<dynamic>);
        final String text =
            ayahs.map((dynamic a) => (a as List<dynamic>)[2] as String).join(' ');
        final TextStyle style = TextStyle(
            fontFamily: IqraFonts.mushaf, fontSize: face, height: 2.58);
        final TextPainter tp = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.justify,
          strutStyle: StrutStyle(
              fontFamily: IqraFonts.mushaf,
              fontSize: face,
              height: 2.58,
              forceStrutHeight: true),
        )..layout(maxWidth: width);
        final int lines = tp.computeLineMetrics().length;
        out.add('p$pg=${lines}L/${(lines * face * 2.58).toStringAsFixed(0)}dp');
        tp.dispose();
      }
      // ignore: avoid_print
      print('FACE=$face ${out.join(' ')}');
    }
    // ignore: avoid_print
    print('SCREEN 844dp, frame block is 79% = 667dp');
  });
}
