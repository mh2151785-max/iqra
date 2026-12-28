// The launch screen's sequence, captured frame by frame so it can be watched
// rather than described.
//
// The controller runs on the test's clock, so a frame here is the frame at that
// millisecond of the sequence every time: 50 ms apart, from 0 to 2100, which is
// the 20 fps the GIF is assembled at.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'package:iqra/ui/splash_page.dart';

Future<void> _font(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _font('CormorantGaramond',
        <String>['packages/iqra_theme/fonts/CormorantGaramond-VariableFont_wght.ttf']);
  });

  testWidgets('splash sequence', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final Directory out = Directory('/tmp/splashframes')
      ..createSync(recursive: true);
    for (final FileSystemEntity f in out.listSync()) {
      f.deleteSync();
    }

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.dark(),
        home: const SplashPage(),
      ),
    ));
    // The two mark files are decoded by the engine, not by the widget tree: give
    // it real time to finish before the first frame is read, or the early frames
    // would be a picture of the images not being there yet.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump();

    Future<void> shoot(int i) async {
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image img = await b.toImage(pixelRatio: 2);
        final ByteData? png =
            await img.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/f${i.toString().padLeft(3, '0')}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
        img.dispose();
      });
    }

    await shoot(0);
    for (int i = 1; i <= 42; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await shoot(i);
    }
    // 42 * 50 = 2100 ms: the last frame is the screen the app hands over from.
    // ignore: avoid_print
    print('frames written: ${out.listSync().length} in ${out.path}');
  });
}
