import 'dart:async';
// The recitation belongs to the reader.
//
// He left the reader and the sound kept playing, with the bar on the Qur'an tab
// as the only way to stop it: «بيفضل شغال وبفضل ادور هو فين». Leaving the reader
// now stops it and clears the state, so the bar cannot claim something is
// playing when the screen that owns it is gone.
import 'dart:io';

import 'package:flutter/material.dart';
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
import 'package:iqra/ui/mushaf_pagination.dart';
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
    await cacheSurahNames();
  });

  Future<void> settle(WidgetTester tester, [int ms = 300]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 60));
  }

  testWidgets('leaving the reader keeps the recitation playing',
      (WidgetTester tester) async {
    final AudioService a = AudioService.instance;
    a.recitation = const Recitation(
        id: 9, name: 'أبو بكر الشاطري', style: 'مرتل', base: 'test');
    a.surah = 2;
    a.surahName = 'البقرة';
    a.currentAyah = 27;
    a.timings = <AyahTiming>[const AyahTiming(27, 0, 20000)];
    a.debugSetPlaying(true);

    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const ReaderPage(page: 3),
    ));
    for (int i = 0; i < 30 && !MushafLayout.instance.ready; i++) {
      await settle(tester);
    }
    await settle(tester, 600);
    expect(find.byType(MiniPlayer), findsOneWidget,
        reason: 'the reader shows the bar while it owns the recitation');

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const Scaffold(body: SizedBox.shrink()),
    ));
    await settle(tester, 200);

    // The recitation is the app's, not the screen's: it survives the screen,
    // with the bar and the ayah the audio reached (his ask for 1.3.31).
    expect(a.recitation, isNotNull);
    expect(a.currentAyah, 27);
    expect(a.isPlaying, isTrue);
  });

  testWidgets('an explicit stop ends the session and clears the ayah',
      (WidgetTester tester) async {
    final AudioService a = AudioService.instance;
    a.recitation = const Recitation(
        id: 9, name: 'أبو بكر الشاطري', style: 'مرتل', base: 'test');
    a.surah = 2;
    a.surahName = 'البقرة';
    a.currentAyah = 27;
    a.timings = <AyahTiming>[const AyahTiming(27, 0, 20000)];
    a.debugSetPlaying(true);
    // Not awaited: the platform player has no stop to answer in a widget test,
    // and the state is cleared before that call anyway, which is the point of
    // the assertion below.
    unawaited(a.stop());
    await tester.pump();
    expect(a.currentAyah, isNull);
    expect(a.isPlaying, isFalse);
  });
}
