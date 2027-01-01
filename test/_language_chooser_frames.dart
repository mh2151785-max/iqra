// The first-launch language chooser, photographed in both languages and both
// themes. Mockup of the real screen: this pumps LanguagePage itself.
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
import 'package:iqra/ui/language_page.dart';

const double kW = 360;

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
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer))))
        .load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
  });

  Future<void> shot(WidgetTester tester, String name, {required bool dark}) async {
    tester.view.physicalSize = const Size(kW * 3, 800 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 12 * 3);
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark
            ? IqraTheme.dark(tone: IqraPageTone.night)
            : IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: Tr.dir,
          child: w ?? const SizedBox.shrink(),
        ),
        home: LanguagePage(onDone: () {}),
      ),
    ));
    for (int i = 0; i < 3; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 3);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      final String path =
          '/downloads/lang-chooser-$name${dark ? '-dark' : ''}.png';
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT $path');
    });
  }

  for (final bool dark in <bool>[false, true]) {
    testWidgets('chooser ar ${dark ? 'dark' : 'light'}',
        (WidgetTester tester) async {
      await shot(tester, 'ar', dark: dark);
    });
    testWidgets('chooser en ${dark ? 'dark' : 'light'}',
        (WidgetTester tester) async {
      await Settings.instance.setLanguage('en');
      await shot(tester, 'en', dark: dark);
      await Settings.instance.setLanguage('ar');
    });
  }
}
