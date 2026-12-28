// The next-prayer ring's head, at three points round the arc, 1:1.
//
// The dot that carries the light is meant to sit on the arc's leading end,
// centred on the stroke's own centreline. These frames are for looking at that
// joint: early, halfway and near the end, so a fix cannot be right at one
// progress and wrong at another.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'package:iqra/ui/widgets.dart';

const String _out = '/downloads/ring';

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _f('IBMPlexSansArabic', <String>[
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
    Directory(_out).createSync(recursive: true);
  });

  for (final double progress in <double>[0.08, 0.5, 0.92]) {
    final String tag = (progress * 100).round().toString().padLeft(2, '0');
    testWidgets('ring at $tag', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 420);
      tester.view.devicePixelRatio = 4.0;
      tester.view.padding = FakeViewPadding.zero;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext c, Widget? w) => Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
          home: Material(
            color: const Color(0xFF2E3478),
            child: Center(
              child: SizedBox(
                width: 420,
                height: 300,
                child: PrayerHero(
                  label: 'الصلاة القادمة',
                  name: 'الظهر',
                  timeText: '١١:٠٧ م',
                  progress: progress,
                  ringText: '٢:٥٩',
                  metrics: const RingMetrics(
                    diameter: 300,
                    count: 34,
                    unit: 13,
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image img = await b.toImage(pixelRatio: 4);
        final ByteData? png =
            await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/ring-$tag.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('FRAME $_out/ring-$tag.png');
    });
  }
}
