import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/adhkar_page.dart';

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
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 25, 7, 0);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7, 0));
    PrayerService.instance.compute();
  });

  testWidgets('the adhkar screen at three scales', (WidgetTester tester) async {
    // What the data says the cards must show, read from the shipped file by the
    // app's own query.
    final List<AdhkarCategory> cats =
        await tester.runAsync(() => Content.instance.adhkarCategories()) ??
            const <AdhkarCategory>[];
    for (final AdhkarCategory c in cats) {
      // ignore: avoid_print
      print('CAT ${c.slug} "${c.title}" count=${c.itemCount}');
    }
    for (final double scale in <double>[1.0, 1.3, 1.4]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final GlobalKey key = GlobalKey();
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: RepaintBoundary(
            key: key,
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: w ?? const SizedBox.shrink(),
            ),
          ),
        ),
        home: const AdhkarPage(),
      ));
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // The card's own subtitle is a FutureBuilder over a database query: it
      // needs real time to land, not pumped frames.
      for (int round = 0; round < 3; round++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 600)));
        await tester.pump(const Duration(milliseconds: 200));
      }
      // Every card title and its number, off the widgets on screen.
      for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
        final String? d = t.data;
        if (d != null && (d.contains('أذكار') || d.contains('أدعية') || d.contains('ذكرًا'))) {
          // ignore: avoid_print
          print('CARD@$scale "$d"');
        }
      }
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 2);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        final File f =
            File('/downloads/adhkar-cards-${scale.toStringAsFixed(1)}.png');
        f.writeAsBytesSync(png!.buffer.asUint8List());
        // ignore: avoid_print
        print('SHOT ${f.path}');
      });
    }
  });
}
