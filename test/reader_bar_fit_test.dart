// The bar inside the real reader, at his width and his scale, with the name on
// his screenshot - measured, not described.
//
// The synthetic strip fits; his phone clips. So this mounts the actual reader
// page, puts a live session on it, and measures the painted text against the
// bar's own bounds. If it reproduces, the number is here. If it does not, the
// difference is something the reader does that a bare strip does not, and this
// file says so instead of pretending.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/player_page.dart';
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
  const String name = 'مشاري راشد العفاسي';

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
    PrayerService.instance.compute();
  });

  Future<void> settle(WidgetTester tester, [int ms = 400]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('his case, in the real reader, measured', (WidgetTester tester) async {
    // His device: 390 dp wide, and the text scale he runs.
    for (final double scale in <double>[1.0, 1.3, 2.0]) {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
        ),
        home: const ReaderPage(page: 350),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await settle(tester, 500);
      await tester.pump(const Duration(milliseconds: 150));

      // A live session with the name from his screenshot.
      final AudioService a = AudioService.instance;
      a.recitation = const Recitation(id: 1, name: name, style: 'مرتل', base: 'x');
      a.surah = 24;
      a.surahName = 'النور';
      a.currentAyah = 25;
      a.timings = <AyahTiming>[const AyahTiming(25, 0, 30000)];
      a.debugSetPlaying(true);
      a.debugPosition(const Duration(milliseconds: 12000));
      await settle(tester, 300);
      await tester.pump(const Duration(milliseconds: 200));

      final Finder bar = find.byType(MiniPlayer);
      expect(bar, findsOneWidget, reason: 'the bar must be on the reader');
      final Rect card = tester.getRect(bar);
      final Rect nameRect = tester.getRect(find.text(name));
      // Inside the bar, not the reader header, which also says «النور».
      final Rect subRect = tester.getRect(find.descendant(
          of: find.byType(MiniPlayer),
          matching: find.textContaining('الآية')));
      final double over = <double>[
        card.top - nameRect.top,
        subRect.bottom - card.bottom,
      ].reduce((double a, double b) => a > b ? a : b);
      // ignore: avoid_print
      print('READERFIT scale=${scale.toStringAsFixed(2)} '
          'card=[${card.top.toStringAsFixed(1)}..${card.bottom.toStringAsFixed(1)}] '
          'h=${card.height.toStringAsFixed(1)}dp '
          'name=[${nameRect.top.toStringAsFixed(1)}..${nameRect.bottom.toStringAsFixed(1)}] '
          'sub=[${subRect.top.toStringAsFixed(1)}..${subRect.bottom.toStringAsFixed(1)}] '
          'overflow=${over.toStringAsFixed(2)}px');
      expect(over, lessThanOrEqualTo(0.5),
          reason: 'at scale $scale the bar paints its text '
              '${over.toStringAsFixed(1)} px outside its own bounds');
    }
  });
}
