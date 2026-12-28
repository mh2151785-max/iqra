// The prayer tab a moment before sunrise, for the advert: the same screen as
// promo-3-prayer.png at a different real time, so the two frames differ only in
// what the clock drives. 06:45 Cairo: Fajr's window is running (adhan 05:16),
// sunrise is four minutes away, so the Shuruq row is still ahead and says
// «ينتهي وقت الفجر» in normal ink.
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
import 'package:iqra/data/khatma.dart';
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames;
import 'package:iqra/ui/shell.dart';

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
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    Settings.instance.themeMode = ThemeMode.light;
    // The clock, and nothing else, is what differs from the other capture.
    PrayerService.clock = () => DateTime(2026, 12, 26, 6, 45);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 6, 45));
    PrayerService.instance.compute();
    await Khatma.instance.start(fromPage: 1, toPage: 604, days: 30);
    await Settings.instance.setReadingPosition(293, 18, 10);
    // A phone that has granted notifications: the next one it will fire at
    // 06:45 is Dhuhr at 11:57, not the Asr of the other capture.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async {
        switch (call.method) {
          case 'status':
            return <String, dynamic>{
              'notifications': true,
              'exact': true,
              'channelOff': false,
            };
          case 'armed':
            return <String, dynamic>{
              'stored': 5,
              'armed': 5,
              'held': 5,
              'next': DateTime(2026, 12, 26, 11, 57).millisecondsSinceEpoch,
            };
        }
        return null;
      },
    );
    await PrayerNotifications.instance.refreshPermissions();
    await PrayerNotifications.instance.refreshArmed();
  });

  testWidgets('prayer, a moment before sunrise', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(
          padding: EdgeInsets.zero,
          viewPadding: EdgeInsets.zero,
          textScaler: TextScaler.noScaling,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
      ),
      home: RepaintBoundary(key: key, child: const RootShell()),
    ));
    RootShell.tab.value = 1;
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/prayer-before-sunrise-0645.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
