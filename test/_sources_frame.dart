// Two frames of the sources page, at 1:1, for the owner to read the Tanzil
// notice on screen rather than trust that the string was fetched: the page as
// it opens, and the page scrolled to the notice card.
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
import 'package:iqra/data/prayer.dart';
import 'package:iqra/ui/more_page.dart';
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames;

const String _out = '/downloads';
const bool _dark = bool.fromEnvironment('DARK');

Future<void> _f(String fam, List<String> a) async {
  final FontLoader l = FontLoader(fam);
  for (final String p in a) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(p)));
  }
  await l.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _f('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _f('IBMPlexSansArabic', <String>[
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
    Directory(_out).createSync(recursive: true);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    PrayerService.instance.compute();
    expect(Content.instance.ready, isTrue, reason: '${Content.instance.initError}');
  });

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image img = await b.toImage(pixelRatio: 6);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('FRAME $_out/$name.png');
  }

  Future<void> dragTo(WidgetTester tester, Finder target) async {
    for (int i = 0; i < 40; i++) {
      if (target.evaluate().isNotEmpty) return;
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
      await tester.pump(const Duration(milliseconds: 60));
    }
    throw StateError('not reached: ${target.describeMatch(Plurality.many)}');
  }

  testWidgets('sources page: top and the notice', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(2160, 4680);
    tester.view.devicePixelRatio = 6.0;
    tester.view.padding = FakeViewPadding.zero;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(tone: IqraPageTone.paper),
        darkTheme: IqraTheme.dark(tone: IqraPageTone.night),
        themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: const Material(child: SourcesPage()),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1400)));
    await tester.pump(const Duration(milliseconds: 200));
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      await tester.tapAt(const Offset(180, 40));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));
    await shoot(tester, key, _dark ? 'sources-top-dark' : 'sources-top');

    // Down to the notice itself, by asking for it rather than by guessing a
    // drag distance: the card's height depends on how many lines the notice
    // takes, so a fixed offset either stops short or sails past it.
    await tester.scrollUntilVisible(
      find.textContaining('PLEASE DO NOT REMOVE'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 200));
    await shoot(tester, key, _dark ? 'sources-notice-dark' : 'sources-notice');

    // The surah-name credit, added 28 December with the licence pass. Dragging
    // by hand rather than scrollUntilVisible: the page builds lazily, so a
    // finder that must match before the drag starts cannot be used.
    await dragTo(tester, find.textContaining('quransunna.org'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 200));
    await shoot(tester, key, _dark ? 'sources-names-dark' : 'sources-names');

    // The tafsir card, with the publisher line, the terms link and the route
    // for a note.
    await dragTo(tester, find.textContaining('أبلغ عن ملاحظة على التفسير'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 200));
    await shoot(tester, key, _dark ? 'sources-tafsir-dark' : 'sources-tafsir');
  });
}
