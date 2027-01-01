// The app's own artwork, out of the app: the wordmark exactly as the launch
// screen sets it, at a size an ad can use, on navy and on nothing.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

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
    await _font('CormorantGaramond', <String>[
      'packages/iqra_theme/fonts/CormorantGaramond-VariableFont_wght.ttf',
    ]);
  });

  testWidgets('the wordmark', (WidgetTester tester) async {
    // The launch screen's own style, letter for letter.
    final TextStyle style = IqraType.hero
        .style(color: IqraPageColors.goldNight, family: IqraFonts.wordmark)
        .copyWith(
          fontSize: 38.4,
          fontWeight: FontWeight.w500,
          fontVariations: const <FontVariation>[FontVariation('wght', 500)],
          letterSpacing: 1.5,
        );

    Future<void> shoot(String name, Color? ground) async {
      final GlobalKey key = GlobalKey();
      tester.view.physicalSize = const Size(600 * 3, 200 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: ground ?? const Color(0x00000000),
          child: Center(
            child: Text('iqra', style: style, textDirection: TextDirection.ltr),
          ),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image img = await b.toImage(pixelRatio: 8);
        final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
        final String path = '/downloads/$name.png';
        File(path).writeAsBytesSync(png!.buffer.asUint8List());
        // ignore: avoid_print
        print('SHOT $path ${img.width}x${img.height}');
      });
    }

    await shoot('iqra-wordmark-gold', null);
    await shoot('iqra-wordmark-gold-navy', const Color(0xFF131629));
  });
}
