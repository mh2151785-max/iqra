// The salawat reminder's options, as frames off the real screens.
//
// Run with the placement asked for:
//   flutter test test/_salawat_options.dart --dart-define=SALAWAT_PREVIEW=1
//   flutter test test/_salawat_options.dart --dart-define=SALAWAT_PREVIEW=2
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
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/bookmarks.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart' show AlertsPage;
import 'package:iqra/ui/salawat_design.dart';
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
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 25, 7);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7));
    PrayerService.instance.compute();
    Khatma.instance.clock = () => DateTime(2026, 12, 25, 8);
    await Khatma.instance.init();
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await HomeAyahCache.instance.preload(DateTime(2026, 12, 25, 7));
    await DailyHifz.instance.markShown(DateTime(2026, 12, 25, 7));
    await Settings.instance.setDailyMessageNotify(true);
    await Settings.instance.setSalawatPerDay(3);
    for (final int m in <int>[9 * 60, 14 * 60, 21 * 60]) {
      await Settings.instance.addSalawatTime(m);
    }
  });

  Future<void> settle(WidgetTester tester, [int ms = 900]) async {
    await tester.runAsync(
      () => Future<void>.delayed(Duration(milliseconds: ms)),
    );
    await tester.pump(const Duration(milliseconds: 60));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }

  Future<GlobalKey> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: Tr.dir,
          child: child ?? const SizedBox.shrink(),
        ),
        home: home,
      ),
    ));
    await settle(tester, 1200);
    return key;
  }

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('$name.png')).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  testWidgets('the alerts screen with the section in place',
      (WidgetTester tester) async {
    final GlobalKey key = await pump(tester, const AlertsPage());
    // Down to the daily message and the new section.
    await tester.drag(find.byType(ListView).first, const Offset(0, -1500));
    await settle(tester, 500);
    await shoot(tester, key, 'alerts-salawat');
  });

  testWidgets('the card in both states, at 390', (WidgetTester tester) async {
    await Settings.instance.setSalawatEnabled(false);
    final GlobalKey key = await pump(
      tester,
      Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
            children: <Widget>[
              const SizedBox(height: IqraSpace.s4),
              const SalawatCard(),
              const SizedBox(height: IqraSpace.s3),
              // The second card is drawn with the switch on, so both states sit
              // in one picture at their real size.
              StatefulBuilder(
                builder: (BuildContext context, StateSetter set) => Column(
                  children: <Widget>[
                    const SalawatCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await shoot(tester, key, 'card-off');
    await Settings.instance.setSalawatEnabled(true);
    await tester.pump(const Duration(milliseconds: 100));
    await settle(tester, 300);
    await shoot(tester, key, 'card-on');
  });

  testWidgets('the settings screen', (WidgetTester tester) async {
    final GlobalKey key = await pump(tester, const SalawatSettingsPage());
    await shoot(tester, key, 'salawat-settings');
  });
}
