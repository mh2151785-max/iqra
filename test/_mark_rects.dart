// Prints the rects the wash actually draws, in the reader's own layout, for
// every ayah of al-Fatiha. Run to see which rect is a sliver and where the
// shape starts and ends against the words.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/quran_page.dart'
    show AyahHighlightPainter, ReaderPage, cacheSurahNames;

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

  testWidgets('rects per ayah in the reader', (WidgetTester tester) async {
    const Recitation rec = Recitation(
        id: 4, name: 'أبو بكر الشاطري', style: 'مرتل', base: 'test');
    const List<AyahTiming> map = <AyahTiming>[
      AyahTiming(1, 0, 4000),
      AyahTiming(2, 4000, 8000),
      AyahTiming(3, 8000, 12000),
      AyahTiming(4, 12000, 16000),
      AyahTiming(5, 16000, 20000),
      AyahTiming(6, 20000, 24000),
      AyahTiming(7, 24000, 28000),
    ];
    AudioService.instance
        .debugInstallTimings(rec: rec, surahNo: 1, name: 'الفاتحة', parsed: map);
    AudioService.instance.debugSetPlaying(true);
    AudioService.instance.debugPosition(const Duration(milliseconds: 1000));

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 0);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const ReaderPage(page: 1),
    ));
    Future<void> settle([int ms = 600]) async {
      await tester.runAsync(
          () => Future<void>.delayed(Duration(milliseconds: ms)));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 50));
    }

    await settle(1400);
    for (int ayah = 1; ayah <= 7; ayah++) {
      AudioService.instance
          .debugPosition(Duration(milliseconds: (ayah - 1) * 4000 + 1000));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final Finder marks = find.byWidgetPredicate(
          (Widget w) => w is CustomPaint && w.painter is AyahHighlightPainter);
      if (marks.evaluate().isEmpty) {
        // ignore: avoid_print
        print('AYAH $ayah: no mark');
        continue;
      }
      final CustomPaint cp = tester.widget<CustomPaint>(marks);
      final AyahHighlightPainter p = cp.painter! as AyahHighlightPainter;
      final RenderBox box = tester.renderObject<RenderBox>(marks);
      final List<Rect> rs = p.markRects(box.size);
      final String desc = rs
          .map((Rect r) =>
              '[x ${r.left.toStringAsFixed(1)}..${r.right.toStringAsFixed(1)} '
              'w ${r.width.toStringAsFixed(1)} y ${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)}]')
          .join(' ');
      // ignore: avoid_print
      print('AYAH $ayah chars ${p.start}..${p.end} box ${box.size.width.toStringAsFixed(1)} '
          'rects ${rs.length}: $desc');
    }
  });
}
