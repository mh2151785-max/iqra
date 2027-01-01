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

import 'package:iqra/core/geomagnetic.dart';
import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('app.iqra/notifications');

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
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lat': 30.0444,
      'lng': 31.2357,
      'placeName': 'القاهرة',
    });
    await Settings.instance.init();
    await Content.instance.init();
    PrayerService.clock = () => DateTime(2026, 12, 25, 12, 0);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 12, 0));
    PrayerService.instance.compute();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      switch (call.method) {
        case 'heading':
          // A real phone four degrees off the qibla: the frame must read
          // qibla 136, phone 140, difference 4, and the mark 4 degrees off the
          // top. The channel reports the magnetic azimuth, so the declination
          // is taken back out of the true heading here.
          return <String, Object?>{
            'azimuth': qiblaBearing(30.0444, 31.2357) + 4.0 - 4.0,
            'accuracy': 3,
            'has': true,
          };
        case 'declination':
          return 4.0;
        case 'hapticsState':
          return <String, Object?>{'has': true, 'silent': false};
        case 'hapticsBlocked':
          return false;
        case 'vibrate':
          return 'ok';
        case 'deviceInfo':
          return <String, Object?>{'manufacturer': 'Samsung', 'model': 'SM-A536'};
      }
      return null;
    });
  });

  Future<void> shot(WidgetTester tester, String name, double scale,
      {double offBy = 4.0}) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      switch (call.method) {
        case 'heading':
          return <String, Object?>{
            'azimuth': qiblaBearing(30.0444, 31.2357) + offBy - 4.0,
            'accuracy': 3,
            'has': true,
          };
        case 'declination':
          return 4.0;
        case 'hapticsState':
          return <String, Object?>{'has': true, 'silent': false};
        case 'hapticsBlocked':
          return false;
        case 'vibrate':
          return 'ok';
      }
      return null;
    });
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
              child: w ?? const SizedBox.shrink()),
        ),
      ),
      home: const QiblaPage(),
    ));
    for (int round = 0; round < 4; round++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump(const Duration(milliseconds: 200));
    }
    // What the screen actually says, read off the widgets.
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = t.data;
      if (d != null && d.trim().isNotEmpty) {
        // ignore: avoid_print
        print('QIBLA@$scale "$d"');
      }
    }
    // ignore: avoid_print
    print('CALIBRATE-BUTTON@$scale ${find.textContaining('إعادة المعايرة').evaluate().length}');
    // ignore: avoid_print
    print('FIGURE8@$scale ${find.textContaining('٨').evaluate().length}');
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      final File f = File('/downloads/$name.png');
      f.writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('SHOT ${f.path}');
    });
  }

  testWidgets('qibla', (WidgetTester tester) async {
    await shot(tester, 'qibla-1.3', 1.3, offBy: 4.0);
    await shot(tester, 'qibla-90deg', 1.3, offBy: 90.0);
    await shot(tester, 'qibla-0deg', 1.3, offBy: 0.0);
  });
}
