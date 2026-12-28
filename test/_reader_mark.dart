// The verse mark on the real reader page: one-line and wrapped, at 360 and 320.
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

  for (final (String name, int page, int surah, int ayah) in <(String, int, int, int)>[
    ('one-line', 1, 1, 5),
    ('wrapped', 99, 4, 132),
    // The case he keeps finding: an ayah that ends mid-line, so the next
    // ayah's number sits immediately after its last word.
    ('mid-line', 499, 3, 3),
  ]) {
    for (final double width in <double>[360, 320]) {
      testWidgets('reader $name at $width', (WidgetTester tester) async {
        tester.view.physicalSize = Size(width * 3, 780 * 3);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        final GlobalKey key = GlobalKey();
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(),
          builder: (BuildContext c, Widget? w) => Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
          home: RepaintBoundary(
            key: key,
            child: ReaderPage(page: page, surah: surah, ayah: ayah),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 900)));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.runAsync(() async {
          final RenderRepaintBoundary b =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final ui.Image image = await b.toImage(pixelRatio: 3);
          final ByteData? png =
              await image.toByteData(format: ui.ImageByteFormat.png);
          File('/downloads/reader-mark-$name-$width.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
