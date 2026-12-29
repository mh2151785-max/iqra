// The four intro screens: which side they start from and which end the active
// dot sits on. Renders page one, then swipes on to page two and three, and
// prints where the capsule is in each.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/welcome_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    final Uint8List icons = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer))))
        .load();
  });

  testWidgets('the intro starts on the right', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'ar';

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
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
        home: WelcomePage(onStart: () {}),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 1400));

    Future<void> shoot(String name) async {
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 2);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('/downloads/b29').createSync(recursive: true);
        File('/downloads/b29/intro_$name.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
      // The capsule is the only 24 dp wide dot in the row.
      final Iterable<Element> dots = find.byWidgetPredicate((Widget w) =>
          w is AnimatedContainer &&
          w.constraints?.maxWidth != null &&
          (w.constraints!.maxWidth - 24).abs() < 0.01).evaluate();
      for (final Element e in dots) {
        final Rect r = tester.getRect(find.byElementPredicate((Element x) => x == e));
        // ignore: avoid_print
        print('CAPSULE $name x ${r.left.toStringAsFixed(1)}..${r.right.toStringAsFixed(1)} y ${r.top.toStringAsFixed(1)}');
      }
    }

    await shoot('page1');

    // In an Arabic walkthrough the pages begin at the right and the row of
    // dots travels leftwards, so the finger moves right to go on.
    for (int i = 2; i <= 4; i++) {
      await tester.fling(find.byType(PageView), const Offset(320, 0), 1200);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(seconds: 2));
      // ignore: avoid_print
      print('PAGE ${i - 1} -> index '
          '${tester.widget<PageView>(find.byType(PageView)).controller!.page}');
      await shoot('page$i');
    }
  });
}
