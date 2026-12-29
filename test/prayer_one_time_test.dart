// One prayer, one time.
//
// After Isha the hero and the alerts line name tomorrow's Fajr while the table
// row used to print today's: two correct numbers for two different days, side by
// side, a minute or two apart. The screen contradicted itself and the countdown
// was the only thing that showed it. This pins the invariant in the two windows
// where it broke: Isha to midnight, and across the midnight rollover.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/format.dart';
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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  Future<void> pumpAt(WidgetTester tester, DateTime at) async {
    PrayerService.clock = () => at;
    PrayerService.instance.debugSetNow(at);
    PrayerService.instance.compute();
    tester.view.physicalSize = const Size(360 * 2, 780 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => Directionality(
        textDirection: TextDirection.rtl,
        child: w ?? const SizedBox.shrink(),
      ),
      home: const Scaffold(body: PrayerPage()),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));
  }

  /// The Fajr row's own time text, as the person reads it.
  String fajrRowTime(WidgetTester tester) {
    // The clock and its «ص»/«م» are laid out as two pieces (the letter sits in
    // a fixed slot so every row starts on one x), so the row's time is read
    // back the way it is read on screen: the two pieces, one space apart.
    final RenderParagraph p = tester.renderObject<RenderParagraph>(
        find.byKey(const ValueKey<String>('prayer-time-fajr')));
    final Finder m =
        find.byKey(const ValueKey<String>('prayer-time-meridiem-fajr'));
    if (m.evaluate().isEmpty) return p.text.toPlainText();
    final RenderParagraph q = tester.renderObject<RenderParagraph>(m);
    return '${p.text.toPlainText()} ${q.text.toPlainText()}';
  }

  for (final DateTime at in <DateTime>[
    DateTime(2026, 12, 26, 19, 27), // after Isha, before midnight
    DateTime(2026, 12, 26, 23, 59),
    DateTime(2026, 12, 27, 0, 1),
  ]) {
    testWidgets('the Fajr row and the hero agree at $at', (WidgetTester tester) async {
      await pumpAt(tester, at);
      final PrayerService pr = PrayerService.instance;
      final ({PrayerSlot slot, DateTime at, bool tomorrow}) next = pr.next();
      expect(next.slot, PrayerSlot.fajr);
      // After Isha the next Fajr is tomorrow's; after midnight it is today's,
      // and both are the same prayer with one time.
      final bool evening = at.hour >= 12;
      expect(next.tomorrow, evening,
          reason: 'the day the next Fajr belongs to');

      final String hero = fmtTimeZoned(next.at,
          latin: Settings.instance.latinDigits, entry: true);
      final String row = fajrRowTime(tester);
      // ignore: avoid_print
      print('AGREE at=$at hero="$hero" row="$row" '
          'tomorrowFajr=${pr.tomorrow[PrayerSlot.fajr]} '
          'todayFajr=${pr.today[PrayerSlot.fajr]}');
      expect(row, hero,
          reason: 'the row must show the same time the hero names');
      PrayerService.instance.disposeTicker();
    });
  }
}
