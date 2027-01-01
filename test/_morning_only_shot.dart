// One morning-only entry, to see what the label above the number says there.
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

  testWidgets('a morning-only entry on the morning card',
      (WidgetTester tester) async {
    final GlobalKey key = GlobalKey();
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)),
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
    Future<void> settle() async {
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      for (int r = 0; r < 3; r++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 500)));
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await settle();
    await tester.tap(find.text('أذكار الصباح'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await settle();
    // Down to the entries the book prints with a morning time only: 93, 94, 95,
    // which sit at positions 19 to 21 of the 23 the morning card shows.
    // Entry 95-(21) is one of the three the book prints with a morning time
    // only: its body opens «اللهم إني أسألك علماً نافعاً».
    await tester.scrollUntilVisible(
        find.textContaining('عِلْماً نَافِعاً، وَرِ'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 200));
    // Back off a little so the label above the entry is in frame too: the card
    // sets its own occasion over its number, and that is the line in question.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 260));
    await tester.pump(const Duration(milliseconds: 200));
    await settle();
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = t.data;
      if (d != null && (d == 'الصباح' || d == 'المساء' || d == 'الصباح والمساء')) {
        // ignore: avoid_print
        print('LABEL "$d"');
      }
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/adhkar-morning-only-1.3.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT /downloads/adhkar-morning-only-1.3.png');
    });
  });
}
