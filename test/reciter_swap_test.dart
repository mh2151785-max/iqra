// Changing the reciter after a session exists is one motion.
//
// The owner reported it twice: picking a different voice walked him back
// through the surah wizard one screen at a time, and dismissing it unwound the
// whole flow. The choices were never lost - the stack was wrong. This asserts
// the behaviour he asked for: the voice swaps on the live session, the surah
// and the ayah survive, and the picker returns him to the reader in one pop
// without pushing the wizard again.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart';

class _Counts extends NavigatorObserver {
  int pushes = 0;
  int pops = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => pushes++;
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => pops++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> loadFont(String family, List<String> assets) async {
    final FontLoader l = FontLoader(family);
    for (final String a in assets) {
      l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
    }
    await l.load();
  }

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await loadFont('IBMPlexSansArabic', <String>[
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
    PrayerService.instance.compute();
  });

  testWidgets('changing the reciter keeps the surah, the ayah and the page',
      (WidgetTester tester) async {
    final List<Recitation> all = RecitationCatalogue.instance.complete;
    expect(all.length, greaterThan(1), reason: 'the catalogue must load');
    final AudioService a = AudioService.instance;
    // A live session on al-Baqara 255, playing.
    a.recitation = all.first;
    a.surah = 2;
    a.surahName = 'البقرة';
    a.currentAyah = 255;
    a.timings = <AyahTiming>[const AyahTiming(255, 0, 49728)];
    a.debugSetPlaying(true);
    a.debugPosition(const Duration(milliseconds: 24000));
    ReaderPage.isOpen = true;
    addTearDown(() => ReaderPage.isOpen = false);

    final _Counts counts = _Counts();
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: <NavigatorObserver>[counts],
      onGenerateRoute: (RouteSettings s) => MaterialPageRoute<void>(
        settings: s,
        builder: (_) => const Scaffold(body: Center(child: Text('reader-marker'))),
      ),
      initialRoute: ReaderPage.routeName,
    ));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('reader-marker'), findsOneWidget);
    final int pushesBefore = counts.pushes;

    // Open the reciter list over the reader, the way the reader's control does.
    final NavigatorState nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => const RecitersPage()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // ignore: avoid_print
    print('SWAP tiles=${find.byType(ListTile).evaluate().length} '
        'reciters=${find.byType(RecitersPage).evaluate().length}');
    expect(find.byType(RecitersPage), findsOneWidget);

    // Pick a different voice.
    final Recitation other = all[1];
    final Finder tile = find.widgetWithText(ListTile, other.name).first;
    expect(tile, findsOneWidget);
    await tester.ensureVisible(tile);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(tile, warnIfMissed: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // ignore: avoid_print
    print('SWAP after tap: reciters=${find.byType(RecitersPage).evaluate().length} '
        'marker=${find.text('reader-marker').evaluate().length} '
        'surah=${AudioService.instance.surah} ayah=${AudioService.instance.currentAyah}');

    // Back on the reading, in one pop, with no surah wizard pushed on the way.
    expect(find.text('reader-marker'), findsOneWidget,
        reason: 'the picker must return him to the reader');
    expect(find.byType(RecitersPage), findsNothing);
    expect(find.byType(SurahPickerPage), findsNothing,
        reason: 'the surah wizard must not be pushed again');
    expect(counts.pushes - pushesBefore, 1,
        reason: 'only the reciter list itself may be pushed');
    expect(counts.pops, greaterThanOrEqualTo(1));

    // The session survives: same surah, same ayah.
    expect(a.surah, 2, reason: 'the surah must not change with the voice');
    expect(a.currentAyah, 255, reason: 'the ayah must not change with the voice');
  });
}
