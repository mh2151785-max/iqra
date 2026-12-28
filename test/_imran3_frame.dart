// His own case: the ayah he circled in the installed build, Al Imran 3, at his
// phone's own aspect, so the mark's edges can be looked at instead of argued
// about. Saves the frame and prints the rects it was drawn from.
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
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart';
import 'support/run_dir.dart';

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
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 5));
    PrayerService.instance.compute();
  });

  for (final int ayah in <int>[3]) {
    testWidgets('Al Imran $ayah', (WidgetTester tester) async {
      final int page = 50;
      final GlobalKey key = GlobalKey();
      tester.view.physicalSize = const Size(590 * 3, 1280 * 3);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: RepaintBoundary(key: key, child: ReaderPage(page: page)),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 900)));
      await tester.pump(const Duration(milliseconds: 300));
      ReaderPage.jump?.call(page: page, surah: 3, ayah: ayah);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 700)));
      await tester.pump(const Duration(milliseconds: 300));

      final List<CustomPaint> paints = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((CustomPaint p) => p.painter is AyahHighlightPainter)
          .toList();
      print('IMRAN page=$page ayah=$ayah painters=${paints.length}');
      for (final CustomPaint p in paints) {
        final AyahHighlightPainter hp = p.painter! as AyahHighlightPainter;
        final Size size = tester.getSize(find.byWidget(p));
        final Offset origin = tester.getTopLeft(find.byWidget(p));
        final AyahMarkLayout layout = hp.computeMarkLayout(size);
        print('IMRAN origin=$origin canvas=$size span=${hp.start}..${hp.end}');
        print('IMRAN rects=${layout.rects.map((Rect r) => '[${r.left.toStringAsFixed(1)},${r.top.toStringAsFixed(1)} ${r.right.toStringAsFixed(1)},${r.bottom.toStringAsFixed(1)}]').join(' ')}');
        print('IMRAN bands=${layout.lineBoxes.map((Rect r) => '[${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)}]').join(' ')}');
      }
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 3);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File(runFile('imran-$ayah.png'))
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
