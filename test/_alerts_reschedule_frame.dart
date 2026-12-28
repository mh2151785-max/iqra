// The alerts card with the control its own sentence asks for, at 1:1: before
// the press and after it, with the outcome printed in place.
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
import 'package:iqra/ui/prayer_page.dart';

const String _out = '/downloads/prayer-screen';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Future<void> _shot(GlobalKey key, String name) async {
  final RenderRepaintBoundary b =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ui.Image img = await b.toImage(pixelRatio: 3);
  final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
  // ignore: avoid_print
  print('FRAME $_out/$name.png');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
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
    PrayerService.clock = () => DateTime(2026, 12, 28, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 28, 12, 5));
    PrayerService.instance.compute();
    Directory(_out).createSync(recursive: true);
  });

  testWidgets('alerts card: the reschedule control and its outcome',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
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
      home: RepaintBoundary(key: key, child: const AlertsPage()),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() => _shot(key, 'alerts-before'));

    final Finder button = find.text('أعِد الجدولة');
    expect(button, findsWidgets);
    final Finder tb = find.ancestor(
      of: button.first,
      matching: find.byType(TextButton),
    );
    // ignore: avoid_print
    print('FOUND textbuttons=${tb.evaluate().length} '
        'onPressed=${tester.widget<TextButton>(tb.first).onPressed != null}');
    await tester.tap(tb.first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() => _shot(key, 'alerts-after'));
    for (final Text w in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = w.data;
      if (d != null && (d.contains('سُجِّل') || d.contains('تعذّر') ||
          d.contains('لا شيء مجدول') || d.contains('مغلقة — لم'))) {
        // ignore: avoid_print
        print('OUTCOME "$d"');
      }
    }

    PrayerService.instance.disposeTicker();
  });
}
