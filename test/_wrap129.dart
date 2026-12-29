import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('page 129 wrap', () async {
    final FontLoader l = FontLoader('UthmanicHafs')
      ..addFont(rootBundle.load('packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf'));
    await l.load();
    final Map<String, dynamic> d =
        jsonDecode(File('/tmp/p129.json').readAsStringSync()) as Map<String, dynamic>;
    final String text = (d['129']['ayahs'] as List<dynamic>)
        .map((dynamic a) => (a as List<dynamic>)[2] as String)
        .join(' ');
    for (final double face in <double>[17.0, 18.0, 19.0, 20.0, 20.7, 21.5, 22.5]) {
      final TextPainter tp = TextPainter(
        text: TextSpan(
            text: text,
            style: TextStyle(
                fontFamily: IqraFonts.mushaf, fontSize: face, height: 2.58)),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.justify,
        strutStyle: StrutStyle(
            fontFamily: IqraFonts.mushaf,
            fontSize: face,
            height: 2.58,
            forceStrutHeight: true),
      )..layout(maxWidth: 357);
      // ignore: avoid_print
      print('FACE=$face lines=${tp.computeLineMetrics().length}');
      tp.dispose();
    }
  });
}
