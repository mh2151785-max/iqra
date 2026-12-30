// The reader's top bar: the surah, then the juz', the revelation place and the
// page. The interesting cases are the boundaries - a page that carries two
// juz's, a page that carries two surahs - because that is where a header that
// picks one value goes quietly wrong.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/prayer.dart';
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
    await cacheSurahNames();
    PrayerService.clock = () => DateTime(2026, 12, 25, 7, 0);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 25, 7, 0));
    PrayerService.instance.compute();
  });

  /// The bar's two lines, read off the widgets that are on screen.
  Future<(String, String, double)> header(WidgetTester tester, int page,
      {double scale = 1.0}) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
      ),
      home: ReaderPage(page: page),
    ));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final Finder titleFinder = find.descendant(
        of: find.byType(AppBar), matching: find.byType(Text));
    final List<Text> texts =
        tester.widgetList<Text>(titleFinder).toList();
    final String title = texts.isNotEmpty ? (texts[0].data ?? '') : '';
    final String meta = texts.length > 1 ? (texts[1].data ?? '') : '';
    return (title, meta, tester.getSize(find.byType(AppBar)).height);
  }

  // The bar names the surah and nothing else. The juz', the revelation place
  // and the page number were a second line in the bar, and the owner had them
  // taken out on 29 December: the printed page carries those four facts in its
  // own head, and the bar repeating them printed the same header twice. This
  // test still asserted the second line long after it was gone, which is what
  // made it red.
  testWidgets('page 42 is named al-Baqarah', (WidgetTester tester) async {
    final (String title, String meta, double h) = await header(tester, 42);
    // ignore: avoid_print
    print('HEADER 42 "$title" | "$meta" | bar=${h.toStringAsFixed(1)}');
    expect(title, 'البقرة');
    expect(meta, isEmpty,
        reason: 'the bar carries the surah only, the page carries the rest');
  });

  testWidgets('page 49 closes al-Baqarah', (WidgetTester tester) async {
    final (String title, String meta, double h) = await header(tester, 49);
    // ignore: avoid_print
    print('HEADER 49 "$title" | "$meta" | bar=${h.toStringAsFixed(1)}');
    expect(title, 'البقرة');
    expect(meta, isEmpty);
  });

  testWidgets('page 582 opens juz 30', (WidgetTester tester) async {
    final (String title, String meta, double h) = await header(tester, 582);
    // ignore: avoid_print
    print('HEADER 582 "$title" | "$meta" | bar=${h.toStringAsFixed(1)}');
    expect(title, 'النبأ');
    expect(meta, isEmpty);
  });

  testWidgets('a page with two surahs names both and drops the designation',
      (WidgetTester tester) async {
    // Found from the data, not guessed: the first page that carries two.
    // A real database call has to run outside the fake clock or the test
    // waits on it for ever - which is why this case timed out rather than
    // failing.
    final List<Ayah> all =
        await tester.runAsync(() => Content.instance.allAyahs()) ??
            const <Ayah>[];
    final Map<int, Set<int>> byPage = <int, Set<int>>{};
    for (final Ayah a in all) {
      (byPage[a.page] ??= <int>{}).add(a.surah);
    }
    final int page = (byPage.entries
            .where((MapEntry<int, Set<int>> e) => e.value.length > 1)
            .map((MapEntry<int, Set<int>> e) => e.key)
            .toList()
          ..sort())
        .first;
    final (String title, String meta, double h) = await header(tester, page);
    // ignore: avoid_print
    print('HEADER two-surah page $page "$title" | "$meta" | bar=${h.toStringAsFixed(1)}');
    expect(title.split('·').length, 2,
        reason: 'a page that carries two surahs names both');
    expect(meta, isEmpty);
  });

  testWidgets('at 2.0 the page keeps at least 40% of the viewport',
      (WidgetTester tester) async {
    // The strip now takes the compact bar's height instead of imposing one, so
    // the bar is the thing that could eat the mushaf at a large scale. This is
    // the floor that says it does not: a bar that gives way is only acceptable
    // while the page still has the larger share of the screen.
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final AudioService a = AudioService.instance;
    a.recitation = const Recitation(
        id: 9, name: 'محمد صديق المنشاوي', style: 'مرتل', base: 'test');
    a.surah = 2;
    a.surahName = 'البقرة';
    a.currentAyah = 255;
    a.timings = <AyahTiming>[const AyahTiming(255, 0, 49728)];
    a.debugSetPlaying(false);
    a.debugPosition(const Duration(milliseconds: 24774));
    await tester.pumpWidget(MaterialApp(
      theme: IqraTheme.light(),
      builder: (BuildContext c, Widget? w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(2.0)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
      ),
      home: const ReaderPage(page: 42),
    ));
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final double vpH = tester.getSize(find.byType(Scaffold).first).height;
    final double pageH = tester.getSize(find.byType(PageView)).height;
    final double barH = tester.getSize(find.byType(MiniPlayer)).height;
    // ignore: avoid_print
    print('GUARD@2.0 page=${pageH.toStringAsFixed(1)} of '
        '${vpH.toStringAsFixed(1)} = ${(pageH / vpH * 100).toStringAsFixed(0)}% '
        'bar=${barH.toStringAsFixed(1)}');
    expect(pageH / vpH, greaterThanOrEqualTo(0.40),
        reason: 'the bar may give way, but not to the point of eating the page');
  });

  testWidgets('at 2.0 the bar grows but stays a fraction of the screen',
      (WidgetTester tester) async {
    final (String title, String meta, double h) =
        await header(tester, 42, scale: 2.0);
    // ignore: avoid_print
    print('HEADER 42@2.0 "$title" | "$meta" | bar=${h.toStringAsFixed(1)} '
        'of 844 = ${(h / 844 * 100).toStringAsFixed(0)}%');
    expect(h, greaterThan(44));
    expect(h, lessThan(160));
  });
}
