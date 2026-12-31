// Render harness only: the date line with four separators, at two text scales,
// so the choice is made by looking at pixels rather than by arguing.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

const String hijri = '٢٣ رجب ١٤٤٨ هـ';
const String gregorian = '١ يناير ٢٠٢٧';

Widget line(String text, double scale) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.dark(),
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 13, fontFamily: 'IBMPlexSansArabic')),
              ),
            ),
          ),
        ),
      ),
    );

Future<void> loadArabicFont() async {
  // The test font has no Arabic glyphs, so a golden would show boxes. The app's
  // own face is loaded instead, which is also what he reads it in.
  final FontLoader loader = FontLoader('IBMPlexSansArabic');
  for (final String path in <String>[
    'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
    'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
  ]) {
    final File f = File(path);
    if (f.existsSync()) {
      loader.addFont(Future<ByteData>.value(
          ByteData.view(f.readAsBytesSync().buffer)));
    }
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadArabicFont);

  final Map<String, String> variants = <String, String>{
    'a_dot': '$hijri · $gregorian',
    'b_bar': '$hijri  |  $gregorian',
    'c_dash': '$hijri  —  $gregorian',
    'd_lines': '$hijri\n$gregorian',
  };

  for (final double scale in <double>[1.0, 1.4]) {
    for (final MapEntry<String, String> v in variants.entries) {
      testWidgets('${v.key} at $scale', (WidgetTester tester) async {
        tester.view.physicalSize = const Size(420, 140);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(line(v.value, scale));
        await tester.pump();
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('shots/date_${v.key}_$scale.png'));
      });
    }
  }
}
