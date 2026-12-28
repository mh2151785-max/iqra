// The countdown ring at the old size and the new one, side by side at one
// width, so the difference is a picture rather than a percentage.
//
// The owner asked for it in those words on 27 December after comparing 84 with
// 100 and saying he could not feel it. Each card is the same hero, the same
// text and the same progress; only RingMetrics differs.
//
// Run: flutter test test/_ring_size_frame.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/ui/widgets.dart';
import 'support/run_dir.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _loadFontFile();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.latinDigits = false;
  });

  Widget hero(RingMetrics m, String caption) => SizedBox(
        width: 390,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                caption,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'IBMPlexSansArabic',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF6B7280),
                ),
              ),
            ),
            PrayerHero(
              label: Tr.t('الصلاة القادمة'),
              name: Tr.t('العشاء'),
              timeText: '٦:٢٥ م',
              ringText: '١:١٠',
              progress: 0.62,
              metrics: m,
            ),
          ],
        ),
      );

  testWidgets('ring size before and after', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(810 * 2, 300 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext c, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: Scaffold(
          backgroundColor: const Color(0xFFF2F3F8),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  hero(RingMetrics.previous, 'قبل · ١٠٠ / ٢٠ / ١١'),
                  const SizedBox(width: 15),
                  hero(RingMetrics.current, 'بعد · ١٣٠ / ٢٦ / ١٣'),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 80));

    for (final String label in <String>['قبل', 'بعد']) {
      // ignore: avoid_print
      print('HERO $label');
    }
    final Finder heroes = find.byType(PrayerHero);
    for (int i = 0; i < heroes.evaluate().length; i++) {
      final Size s = tester.getSize(heroes.at(i));
      // ignore: avoid_print
      print('HERO ${i == 0 ? 'before' : 'after'} height=${s.height}');
    }

    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('ring-before-after.png'))
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}

Future<void> _loadFontFile() async {
  final ByteData bytes = await rootBundle
      .load('/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  final FontLoader loader = FontLoader('MaterialIcons')
    ..addFont(Future<ByteData>.value(bytes));
  await loader.load();
}
