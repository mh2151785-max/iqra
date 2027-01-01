// The adhkar list with morning and evening as two cards, and one of them open.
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
    await _loadFont('IqraNaskh',
        <String>['packages/iqra_theme/fonts/IqraNaskh-Regular.ttf']);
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

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (int round = 0; round < 3; round++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
      final File f = File('/downloads/$name.png');
      f.writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT ${f.path}');
    });
  }

  testWidgets('the list, and each half open', (WidgetTester tester) async {
    final List<AdhkarCategory> cats =
        await tester.runAsync(() => Content.instance.adhkarCategories()) ??
            const <AdhkarCategory>[];
    for (final AdhkarCategory c in cats) {
      // ignore: avoid_print
      print('CAT ${c.slug} "${c.title}" count=${c.itemCount}');
    }
    final List<(int, int?)> m = await tester.runAsync(() =>
            Content.instance.adhkarForCategory('morning',
                occasion: DhikrOccasion.morning)) ??
        const <(int, int?)>[];
    final List<(int, int?)> e = await tester.runAsync(() =>
            Content.instance.adhkarForCategory('evening',
                occasion: DhikrOccasion.evening)) ??
        const <(int, int?)>[];
    // ignore: avoid_print
    print('MORNING_ITEMS=${m.length} EVENING_ITEMS=${e.length}');

    for (final double scale in <double>[1.0, 1.3]) {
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
      await settle(tester);
      for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
        final String? d = t.data;
        if (d != null && d.contains('أذكار')) {
          // ignore: avoid_print
          print('CARD@$scale "$d"');
        }
      }
      await shoot(tester, key, 'adhkar-split-${scale.toStringAsFixed(1)}');

      if (scale == 1.3) {
        // open the morning card from the list, as a person would
        await tester.tap(find.text('أذكار الصباح'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await settle(tester);
        final int cards = find.byType(Card).evaluate().length;
        final int texts = find.byType(Text).evaluate().length;
        // ignore: avoid_print
        print('MORNING_OPEN cards=$cards texts=$texts');
        await shoot(tester, key, 'adhkar-morning-1.3');
        // back, then the evening card
        await tester.pageBack();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await settle(tester);
        await tester.tap(find.text('أذكار المساء'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await settle(tester);
        // ignore: avoid_print
        print('EVENING_OPEN texts=${find.byType(Text).evaluate().length}');
        await shoot(tester, key, 'adhkar-evening-1.3');
      }
    }
  });
}
