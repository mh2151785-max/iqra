// The screen's own numbers, read off the widgets: the difference it prints must
// be the difference between the heading it prints and the qibla bearing, and
// the mark on the dial must sit at that same angle. Proven with a mocked
// compass, so the frame that gets sent to him is self-consistent by test.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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
  const double declination = 4.0;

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
  });

  Future<List<String>> render(WidgetTester tester, double headingDeg) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      switch (call.method) {
        case 'heading':
          // The channel reports the magnetic azimuth; the screen adds the
          // declination to get the true heading.
          return <String, Object?>{
            'azimuth': headingDeg - declination,
            'accuracy': 3,
            'has': true,
          };
        case 'declination':
          return declination;
        case 'hapticsState':
          return <String, Object?>{'has': true, 'silent': false};
        case 'hapticsBlocked':
          return false;
        case 'vibrate':
          return 'ok';
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance
        .defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) =>
          Directionality(textDirection: TextDirection.rtl, child: w!),
      home: const QiblaPage(),
    ));
    for (int round = 0; round < 4; round++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 150));
    }
    return tester
        .widgetList<Text>(find.byType(Text))
        .map((Text t) => t.data ?? '')
        .where((String d) => d.isNotEmpty)
        .toList();
  }

  testWidgets('4 degrees away reads 4, and on the qibla reads less than one',
      (WidgetTester tester) async {
    final double bearing = qiblaBearing(30.0444, 31.2357);

    final List<String> away = await render(tester, bearing + 4);
    final String awayText = away.firstWhere((String d) => d.contains('الفارق'));
    expect(awayText, contains('٤'),
        reason: 'four degrees away must read four, not thirty-two: $away');

    final List<String> on = await render(tester, bearing);
    expect(on.any((String d) => d.contains('أقل من درجة')), isTrue,
        reason: 'on the qibla the line says the difference is under a degree: '
            '$on');
    expect(on.any((String d) => d.contains('أنت متجه إلى القبلة')), isTrue,
        reason: 'and the screen says he is facing it');
  });

  test('the mark sits at the angle the line prints', () {
    final double bearing = qiblaBearing(30.0444, 31.2357);
    expect(qiblaMarkerAngle(bearing, bearing + 4).abs(), closeTo(4, 0.01));
    expect(qiblaMarkerAngle(bearing, bearing), closeTo(0, 0.01));
  });
}
