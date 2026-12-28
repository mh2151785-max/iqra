// The hifz page in the three states the owner asked for: empty, one range due,
// and several ranges. Real renders of the real page, on the app's own ground.
//
// Run: flutter test test/_hifz_page_frame.dart
import 'dart:io';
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
import 'package:iqra/data/hifz.dart';
import 'package:iqra/ui/hifz_page.dart';
import 'package:iqra/ui/quran_page.dart' show cacheSurahNames;
import 'support/run_dir.dart';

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
    final Uint8List icons = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future<ByteData>.value(ByteData.view(icons.buffer))))
        .load();
    await Content.instance.init();
    await cacheSurahNames();
  });

  Future<void> reset({bool introSeen = true}) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'ar';
    Settings.instance.latinDigits = false;
    await Settings.instance.setHifzIntroSeen(introSeen);
    final Hifz h = Hifz.instance;
    h.clock = () => DateTime(2026, 12, 27, 8);
    await h.init();
    for (final HifzItem i in List<HifzItem>.of(h.items)) {
      await h.remove(i.id);
    }
  }

  Future<void> shoot(WidgetTester tester, String name,
      {Future<void> Function()? before}) async {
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
        home: const HifzPage(),
      ),
    ));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 700)),
    );
    await tester.pump(const Duration(milliseconds: 80));
    if (before != null) {
      await before();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump(const Duration(milliseconds: 80));
    }
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      final String? d = t.data;
      if (d != null && d.length < 70) {
        // ignore: avoid_print
        print('TEXT $name "$d"');
      }
    }
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('$name.png')).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  testWidgets('empty', (WidgetTester tester) async {
    await reset();
    await shoot(tester, 'hifz-empty');
  });

  testWidgets('empty with the first-run card', (WidgetTester tester) async {
    await reset(introSeen: false);
    await shoot(tester, 'hifz-intro');
  });

  testWidgets('after «فهمت»: the card is gone and the line stays',
      (WidgetTester tester) async {
    await reset(introSeen: false);
    final Hifz h = Hifz.instance;
    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    await h.markMemorised(a.id);
    h.clock = () => DateTime(2026, 12, 28, 8);
    await shoot(tester, 'hifz-after-fahmt', before: () async {
      await tester.tap(find.text('فهمت'));
      // ignore: avoid_print
      print('INTRO SEEN after tap = ${Settings.instance.hifzIntroSeen}');
    });
  });

  testWidgets('one due', (WidgetTester tester) async {
    await reset();
    final Hifz h = Hifz.instance;
    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    await h.markMemorised(a.id); // due tomorrow
    h.clock = () => DateTime(2026, 12, 28, 8);
    await shoot(tester, 'hifz-one-due');
  });

  testWidgets('several', (WidgetTester tester) async {
    await reset();
    final Hifz h = Hifz.instance;
    final HifzItem a =
        await h.add(surah: 2, fromAyah: 1, toAyah: 7, surahAyahCount: 286);
    await h.markMemorised(a.id);
    final HifzItem b =
        await h.add(surah: 67, fromAyah: 1, toAyah: 14, surahAyahCount: 30);
    await h.markMemorised(b.id);
    await h.add(surah: 36, fromAyah: 1, toAyah: 12, surahAyahCount: 83);
    h.clock = () => DateTime(2026, 12, 30, 8); // both held ranges are due now
    await shoot(tester, 'hifz-several');
  });
}
