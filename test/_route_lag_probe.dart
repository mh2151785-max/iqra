// #6, the measurement the owner asked for: the transition itself, not the
// first frame of a screen. Each push is driven one 16 ms frame at a time for
// 300 ms and every pump is timed, so a long frame shows up where it happens -
// at the start of the animation (the destination built inside the transition)
// or in the middle of it.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/help_page.dart';
import 'package:iqra/ui/more_page.dart';
import 'package:iqra/ui/prayer_page.dart';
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

  final Map<String, Widget> targets = <String, Widget>{
    'about': const AboutPage(),
    'help': const HelpPage(),
    'qibla': const QiblaPage(),
    'reader': const ReaderPage(page: 42),
  };

  for (final MapEntry<String, Widget> e in targets.entries) {
    testWidgets('push to ${e.key}', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: IqraTheme.light(),
        home: const MorePage(),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      final NavigatorState nav =
          tester.state<NavigatorState>(find.byType(Navigator).first);
      final List<double> frames = <double>[];
      final Stopwatch sw = Stopwatch()..start();
      nav.push(MaterialPageRoute<void>(builder: (_) => e.value));
      for (int i = 0; i < 19; i++) {
        final Stopwatch f = Stopwatch()..start();
        await tester.pump(const Duration(milliseconds: 16));
        f.stop();
        frames.add(f.elapsedMicroseconds / 1000);
      }
      sw.stop();
      final List<double> sorted = List<double>.of(frames)..sort();
      final int long = frames.where((double m) => m > 16.7).length;
      print('ROUTE ${e.key} first=${frames.first.toStringAsFixed(1)}ms '
          'median=${sorted[9].toStringAsFixed(1)}ms '
          'p90=${sorted[17].toStringAsFixed(1)}ms '
          'max=${sorted.last.toStringAsFixed(1)}ms '
          'long=${long}/19 total=${sw.elapsedMilliseconds}ms');
    });
  }
}
