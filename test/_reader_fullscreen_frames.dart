// Frames for the full-screen reader: the page alone, then the same page with
// both bars up. Same widget tree, same fonts, same data as the app.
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
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/reader_chrome.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _loadFontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _loadFontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
  });

  Future<void> settle(WidgetTester tester, [int ms = 400]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('reader frames: bars hidden and bars shown', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 0);
    addTearDown(tester.view.reset);

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ReaderPage(page: 589),
      ),
    ));
    await settle(tester, 1200);

    Future<void> shoot(String path) async {
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 3);
        final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    await shoot('/downloads/reader-full-hidden.png');
    final Rect pageHidden = tester.getRect(find.byType(ReaderChrome));

    await tester.tapAt(tester.getCenter(find.byType(ReaderChrome)));
    await tester.pumpAndSettle();
    expect(tester.state<ReaderChromeState>(find.byType(ReaderChrome)).visible, isTrue);
    await shoot('/downloads/reader-full-shown.png');
    final Rect pageShown = tester.getRect(find.byType(ReaderChrome));
    // ignore: avoid_print
    print('FRAMES hidden=$pageHidden shown=$pageShown');
  });
}
