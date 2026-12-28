// Which text size produced the arrival golden? A throwaway probe: render the
// same route the golden renders, at each of the five steps, and print the size
// plus the first line's words so the frame can be matched to a step.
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

import 'support/run_dir.dart';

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

  for (final int step in <int>[0, 1, 2, 3, 4]) {
    testWidgets('probe step $step', (WidgetTester tester) async {
      Settings.instance.mushafStep = step;
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const ReaderPage(surah: 2, ayah: 255),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 900)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 400));

      final Finder inPage = find.descendant(
        of: find.byType(PageView),
        matching: find.byType(RichText),
      );
      int lines = 0;
      double size = 0;
      String first = '';
      for (final RichText run in tester.widgetList<RichText>(inPage)) {
        final String text = run.text.toPlainText();
        if (text.trim().isEmpty) continue;
        lines++;
        if (size == 0) size = run.text.style?.fontSize ?? 0;
        if (first.isEmpty) first = text.substring(0, text.length > 24 ? 24 : text.length);
      }
      // ignore: avoid_print
      print('PROBE step=$step lines=$lines size=${size.toStringAsFixed(2)} '
          'first="$first"');
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 2);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File(runFile('arrival-step$step.png'))
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
