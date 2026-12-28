// #6, the measurement only: how long each screen takes to build its first
// frame on this machine, and what that frame builds. No change to the app.
//
// The number is the median of 15 runs of a cold pumpWidget of that screen at
// the phone's own size, in milliseconds of wall clock. It is not a device
// profile - a headless test has no GPU and no release AOT - but it compares
// screens against each other on the same machine, which is what "one screen
// lags and another does not" needs.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/home_page.dart';
import 'package:iqra/ui/prayer_page.dart';
import 'package:iqra/ui/quran_page.dart';
import 'package:iqra/ui/more_page.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage;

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
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 5));
    PrayerService.instance.compute();
  });

  final Map<String, Widget Function()> screens = <String, Widget Function()>{
    'home': () => const HomePage(),
    'prayer': () => const PrayerPage(),
    'quran-hub': () => const QuranPage(),
    'more': () => const MorePage(),
    'reader-p1': () => const ReaderPage(page: 1),
    'reader-p300': () => const ReaderPage(page: 300),
  };

  for (final MapEntry<String, Widget Function()> e in screens.entries) {
    testWidgets('first frame: ${e.key}', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      final List<double> ms = <double>[];
      for (int i = 0; i < 15; i++) {
        final Stopwatch sw = Stopwatch()..start();
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(),
          home: e.value(),
        ));
        sw.stop();
        ms.add(sw.elapsedMicroseconds / 1000);
        // Let any post-frame work land before the next cold build.
        await tester.pump(const Duration(milliseconds: 16));
      }
      ms.sort();
      print('LAG ${e.key} median=${ms[7].toStringAsFixed(1)}ms '
          'p90=${ms[13].toStringAsFixed(1)}ms min=${ms.first.toStringAsFixed(1)}ms '
          'max=${ms.last.toStringAsFixed(1)}ms');
    });
  }
}
