// The prayer tab's table at one held clock, to check that it and the home
// strip now say the same thing with the same colours.
//
// 17:10 on 25 December: maghrib began eight minutes ago (red), isha is the
// prayer he waits for (blue), and fajr, dhuhr and asr are grey.
//
// Run: flutter test test/_prayer_marks_frames.dart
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
import 'package:iqra/data/notifications.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/prayer_page.dart' show PrayerPage;
import 'package:iqra/ui/widgets.dart' show PrayerHero;
import 'support/run_dir.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Future<void> _loadFontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader l = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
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
    await _loadFontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.themeMode = ThemeMode.light;
    Settings.instance.language = 'ar';
    PrayerService.clock = () => DateTime(2026, 12, 25, 17, 10);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 17, 10));
    PrayerService.instance.compute();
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
              'next': DateTime(2026, 12, 25, 18, 25).millisecondsSinceEpoch,
            };
        }
        return null;
      },
    );
    await PrayerNotifications.instance.refreshPermissions();
    await PrayerNotifications.instance.refreshArmed();
  });

  testWidgets('prayer table marks', (WidgetTester tester) async {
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
        builder: (BuildContext c, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: PrayerPage()),
      ),
    ));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 900)),
    );
    await tester.pump(const Duration(milliseconds: 80));

    for (final String k in <String>[
      'fajr',
      'sunrise',
      'dhuhr',
      'asr',
      'maghrib',
      'isha',
    ]) {
      final Finder name = find.byKey(ValueKey<String>('prayer-name-$k'));
      final Finder time = find.byKey(ValueKey<String>('prayer-time-$k'));
      final Finder state = find.byKey(ValueKey<String>('prayer-state-$k'));
      if (name.evaluate().isEmpty) continue;
      final Text n = tester.widget<Text>(name);
      final Text tm = tester.widget<Text>(time);
      final Text? st = state.evaluate().isEmpty
          ? null
          : tester.widget<Text>(state);
      String hex(Color? c) => c == null ? 'null' : c.toARGB32().toRadixString(16);
      // ignore: avoid_print
      print('ROW $k name=${hex(n.style?.color)} '
          'w=${n.style?.fontWeight?.value} time=${hex(tm.style?.color)} '
          'w=${tm.style?.fontWeight?.value} '
          'word="${st?.data}" wordInk=${hex(st?.style?.color)}');
    }

    for (final Element e in find.byType(PrayerHero).evaluate()) {
      // ignore: avoid_print
      print('HERO size=${e.size}');
    }

    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('prayer-table-marks.png'))
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
