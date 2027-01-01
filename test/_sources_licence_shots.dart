// The sources page in light and dark: the Tanzil notice card, the adhkar
// section's head (the waqf line), and its edition rows (year, ISBN, the book's
// page).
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
    await _f('IqraNaskh',
        <String>['packages/iqra_theme/fonts/IqraNaskh-Regular.ttf']);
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
      final ui.Image img = await b.toImage(pixelRatio: 3);
      final ByteData? png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('FRAME /downloads/$name.png');
  }

  Future<void> dragTo(WidgetTester tester, Finder target) async {
    for (int i = 0; i < 60; i++) {
      if (target.evaluate().isNotEmpty) return;
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -240));
      await tester.pump(const Duration(milliseconds: 60));
    }
    throw StateError('not reached');
  }

  for (final bool dark in <bool>[false, true]) {
    testWidgets('sources: ${dark ? 'dark' : 'light'}',
        (WidgetTester tester) async {
      final String tag = dark ? 'dark' : 'light';
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = FakeViewPadding.zero;
      addTearDown(tester.view.reset);
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: IqraTheme.light(tone: IqraPageTone.paper),
          darkTheme: IqraTheme.dark(tone: IqraPageTone.night),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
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

      // 1. the Tanzil card, at its verbatim notice
      await dragTo(tester, find.textContaining('PLEASE DO NOT REMOVE'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 200));
      await shoot(tester, key, 'src-quran-$tag');

      // the tail of the notice and the link that follows it
      await dragTo(tester, find.text('https://tanzil.net'));
      for (int i = 0; i < 3; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -240));
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pump(const Duration(milliseconds: 200));
      await shoot(tester, key, 'src-quran-link-$tag');

      // 2. the adhkar section's head: the waqf line
      await dragTo(tester, find.text('وقف لله تعالى'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 200));
      await shoot(tester, key, 'src-adhkar-head-$tag');

      // 3. the edition rows: year, ISBN, the book's page
      await dragTo(tester, find.textContaining('ردمك'));
      for (int i = 0; i < 3; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -240));
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 200));
      await shoot(tester, key, 'src-adhkar-edition-$tag');
    });
  }
}
