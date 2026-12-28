// The ⇅ mark on a page that scrolls.
//
// A page whose content is taller than its frame at the chosen size scrolls
// inside that frame, and the reader marks it beside the page number. Both
// failure directions are quiet: a mark on a page that fits teaches the reader
// to ignore it, and no mark on a page that scrolls leaves a cut page with no
// explanation.
//
// Measured inside the shell, because that is the box the reader really gets.
// The frame reports its overflow in a post-frame callback and the mark is drawn
// on the frame after that, so the helper pumps until the reader has settled
// rather than trusting one frame - which is exactly how this was first reported
// as a defect when it was only under-pumped.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames, openReader;
import 'package:iqra/ui/shell.dart';

Future<void> _font(String family, List<String> assets) async {
  final loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await _font('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _font('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
    ]);
    final Uint8List bytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer))))
        .load();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await RecitationCatalogue.instance.load();
    await cacheSurahNames();
    PrayerService.instance.compute();
  });

  testWidgets('the mark is on the pages that scroll and nowhere else',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    Settings.instance.mushafStep = 2;

    final Widget app = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const RootShell(),
    );

    Future<bool> markOn(int page) async {
      // A blank tree between pages: the reader is pushed as a route, and
      // re-pumping the same app instance would keep the route it left behind.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(app);
      await tester.pump(const Duration(milliseconds: 60));
      RootShell.tab.value = 2;
      await tester.pump(const Duration(milliseconds: 80));
      openReader(tester.element(find.byType(RootShell)), page: page);
      // The frame lays out, reports in a post-frame callback, the reader sets
      // state, and the bar draws the mark on the following frame.
      for (int i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
      }
      final bool marked = find.byIcon(Icons.swap_vert).evaluate().isNotEmpty;
      // No pageBack: each call starts from a fresh pumpWidget, so the reader is
      // rebuilt rather than popped - the reader is a full-screen route with no
      // back button for the harness to press.
      return marked;
    }

    // The densest pages at the default reading size: the ones that scroll, and
    // the ones that used to be clipped by the old 2 dp absorption.
    for (final int p in <int>[552, 565, 576, 77]) {
      expect(await markOn(p), isTrue,
          reason: 'page $p scrolls at this size and must say so');
    }
    // Pages that fit: no mark, or the mark means nothing.
    for (final int p in <int>[1, 42, 100, 604]) {
      expect(await markOn(p), isFalse,
          reason: 'page $p fits at this size and must not carry the mark');
    }
  });
}
