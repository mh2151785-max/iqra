// The real home screen with the month card in place of the date line.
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
import 'package:iqra/data/hijri_table.dart';
import 'package:iqra/data/home_ayah.dart';
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notes.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/date_pill.dart';
import 'package:iqra/ui/home_page.dart';
import 'package:iqra/ui/month_calendar.dart';
import 'package:iqra/ui/widgets.dart' show PrayerHero;
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames;

Future<void> _font(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _fontFile(String family, String path) async {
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
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IqraNaskh',
        <String>['packages/iqra_theme/fonts/IqraNaskh-Regular.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _fontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await HijriTable.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    // The day he is actually living in, so the card opens on the real month.
    PrayerService.clock = () => DateTime(2027, 1, 1, 7);
    PrayerService.instance.debugSetNow(DateTime(2027, 1, 1, 7));
    PrayerService.instance.compute();
    Khatma.instance.clock = () => DateTime(2027, 1, 1, 8);
    await Khatma.instance.init();
    await Bookmarks.instance.init();
    await Notes.instance.init();
    await HomeAyahCache.instance.preload(DateTime(2027, 1, 1, 7));
    await DailyHifz.instance.markShown(DateTime(2027, 1, 1, 7));
  });

  Future<void> shot(WidgetTester tester, String name, double scale,
      {String action = 'home', bool dark = false}) async {
    final DateTime day = DateTime(2027, 1, 1, 7);
    PrayerService.clock = () => day;
    PrayerService.instance.debugSetNow(day);
    PrayerService.instance.compute();
    await tester.runAsync(() async {
      try {
        await HomeAyahCache.instance.preload(day);
      } catch (_) {}
    });
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 16 * 2);
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark
            ? IqraTheme.dark(tone: IqraPageTone.night)
            : IqraTheme.light(tone: IqraPageTone.paper),
        builder: (BuildContext context, Widget? child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: Tr.dir,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        home: const Scaffold(body: HomePage()),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump(const Duration(milliseconds: 80));

    if (action == 'calendar') {
      await tester.tap(find.byKey(const Key('home-date-pill')));
      await tester.pump();
      for (int i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    final Rect pill = tester.getRect(
        find.byType(HomeDatePill, skipOffstage: false));
    final Rect hero = tester.getRect(
        find.byType(PrayerHero, skipOffstage: false));
    final String slot = PrayerService.instance.next().slot.ar;
    final Rect nextRect =
        tester.getRect(find.text(slot, skipOffstage: false).first);
    final Finder cardF = find.byType(HomeMonthCard, skipOffstage: false);
    final String cardInfo = cardF.evaluate().isEmpty
        ? 'card none'
        : 'card L${tester.getRect(cardF).left.round()} '
            'R${tester.getRect(cardF).right.round()} '
            'H${tester.getRect(cardF).height.round()}';
    // ignore: avoid_print
    print('HOME $name scale=$scale $action dark=$dark '
        'pill L${pill.left.round()} R${pill.right.round()} '
        'H${pill.height.round()} top${pill.top.round()} | '
        'hero top${hero.top.round()} L${hero.left.round()} '
        'R${hero.right.round()} | nextTop=${nextRect.top.round()} '
        'nextBottom=${nextRect.bottom.round()} | $cardInfo');

    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 2);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  testWidgets('home pill 1.0', (WidgetTester tester) async {
    await shot(tester, 'home-pill-1.0', 1.0);
  });
  testWidgets('home pill 1.3', (WidgetTester tester) async {
    await shot(tester, 'home-pill-1.3', 1.3);
  });
  testWidgets('home pill dark 1.0', (WidgetTester tester) async {
    await shot(tester, 'home-pill-dark-1.0', 1.0, dark: true);
  });
  testWidgets('home pill dark 1.3', (WidgetTester tester) async {
    await shot(tester, 'home-pill-dark-1.3', 1.3, dark: true);
  });
  testWidgets('calendar light 1.0', (WidgetTester tester) async {
    await shot(tester, 'calendar-light-1.0', 1.0, action: 'calendar');
  });
  testWidgets('calendar light 1.3', (WidgetTester tester) async {
    await shot(tester, 'calendar-light-1.3', 1.3, action: 'calendar');
  });
  testWidgets('calendar dark 1.0', (WidgetTester tester) async {
    await shot(tester, 'calendar-dark-1.0', 1.0,
        action: 'calendar', dark: true);
  });
  testWidgets('calendar dark 1.3', (WidgetTester tester) async {
    await shot(tester, 'calendar-dark-1.3', 1.3,
        action: 'calendar', dark: true);
  });
}
