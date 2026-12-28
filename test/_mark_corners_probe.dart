// Probe: which ayahs actually show the oval end? Walks the real reader page,
// lights each ayah in turn through the app's own jump, and reports the shape
// of every mark it draws - the number of lines and the width of the first and
// last line - so the committed test can be pointed at the cases he sees.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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

  testWidgets('probe short ends', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const ReaderPage(page: 2),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 300));

    for (final int page in <int>[2, 3, 4, 5, 40, 99, 200, 300, 499, 603]) {
      ReaderPage.jump?.call(page: page);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 200));
      final List<Ayah> ayahs = MushafLayout.instance.ayahsOfPage(page);
      for (final Ayah a in ayahs) {
        ReaderPage.jump?.call(page: page, surah: a.surah, ayah: a.ayah);
        await tester.pump(const Duration(milliseconds: 120));
        final List<CustomPaint> paints = tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .where((CustomPaint p) => p.painter is AyahHighlightPainter)
            .toList();
        if (paints.isEmpty) continue;
        final CustomPaint p = paints.first;
        final AyahHighlightPainter hp = p.painter! as AyahHighlightPainter;
        final Size size = tester.getSize(find.byWidget(p));
        final AyahMarkLayout layout = hp.computeMarkLayout(size);
        if (layout.rects.isEmpty) continue;
        final List<Rect> rs = List<Rect>.of(layout.rects)
          ..sort((Rect x, Rect y) => x.top.compareTo(y.top));
        final double firstW = rs.first.width;
        final double lastW = rs.last.width;
        if (rs.length >= 2 && (firstW < 110 || lastW < 110)) {
          print('PROBE page=$page ayah=${a.surah}:${a.ayah} lines=${rs.length} '
              'firstW=${firstW.toStringAsFixed(1)} '
              'lastW=${lastW.toStringAsFixed(1)} '
              'text="${a.text.length} chars"');
        }
      }
    }
  });
}
