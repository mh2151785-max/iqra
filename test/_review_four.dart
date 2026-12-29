// Two screens for the review sheet: the tasbih reached from a route (so the
// back arrow is there) and the Quran hub with its page card.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/adhkar_page.dart';
import 'package:iqra/ui/quran_page.dart';

Future<void> _font(String family, String path) async {
  final FontLoader l = FontLoader(family)
    ..addFont(Future<ByteData>.value(rootBundle.load(path)));
  await l.load();
}

Future<void> _shot(GlobalKey key, String name) async {
  final RenderRepaintBoundary b =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ui.Image image = await b.toImage(pixelRatio: 2);
  final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
  Directory('/downloads/review4').createSync(recursive: true);
  File('/downloads/review4/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  // ignore: avoid_print
  print('SHOT $name');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _font(IqraFonts.mushaf, 'packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf');
    await _font(IqraFonts.ui, 'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf');
    await _font('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    await Content.instance.init();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lastSurah': 2,
      'lastAyah': 255,
      'lastPage': 42,
      'tasbihDhikr': 'سبحان الله',
      'tasbihCount': 0,
      'tasbihTarget': 0,
      'tasbihHaptic': false,
    });
    await Settings.instance.init();
  });

  testWidgets('tasbih from a route', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    final GlobalKey<NavigatorState> nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: nav,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext c, Widget? child) => Directionality(
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    ));
    nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => const TasbihPage()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => _shot(key, 'tasbih'));
  });

  testWidgets('quran hub', (WidgetTester tester) async {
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
        home: const Scaffold(body: QuranPage()),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() => _shot(key, 'quran'));
  });
}
