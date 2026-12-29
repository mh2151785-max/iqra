// The three counter shapes, drawn by the real screen.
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
import 'package:iqra/core/strings.dart';
import 'package:iqra/ui/adhkar_page.dart';

Future<void> _font(String family, String path) async {
  final FontLoader l = FontLoader(family)
    ..addFont(Future<ByteData>.value(rootBundle.load(path)));
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _font(IqraFonts.mushaf, 'packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf');
    await _font('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    Directory('/downloads/misbaha-shapes').createSync(recursive: true);
  });

  for (final (int shape, String name) in <String>['circle', 'raised', 'beads'].indexed) {
    testWidgets('shape $name', (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'tasbihDhikr': 'سبحان الله',
        'tasbihCount': 7,
        'tasbihTarget': 0,
        'tasbihHaptic': false,
        'tasbihShape': shape,
      });
      await Settings.instance.init();
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = FakeViewPadding.zero;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext c, Widget? child) => Directionality(
            textDirection: Tr.dir,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const TasbihPage(),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 2);
        final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/misbaha-shapes/$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('SHOT $name');
    });
  }
}
