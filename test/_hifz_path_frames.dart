// The daily question about a hifz range: asking, «yes», and «no».
//
// Run: flutter test test/_hifz_path_frames.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/data/daily_hifz.dart';
import 'package:iqra/data/hifz.dart';
import 'package:iqra/ui/daily_hifz_sheet.dart';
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
    final Uint8List iconBytes = File(
            '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    final FontLoader icons = FontLoader('MaterialIcons')
      ..addFont(Future<ByteData>.value(ByteData.view(iconBytes.buffer)));
    await icons.load();
    await Content.instance.init();
    await cacheSurahNames();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    Settings.instance.language = 'ar';
    await DailyHifz.instance.init();
    final Hifz h = Hifz.instance;
    h.clock = () => DateTime(2026, 12, 27, 8);
    await h.init();
    for (final HifzItem i in List<HifzItem>.of(h.items)) {
      await h.remove(i.id);
    }
    await h.add(surah: 2, fromAyah: 4, toAyah: 9, surahAyahCount: 286);
  });

  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    // A tapped button keeps focus, and a focused button is drawn with the
    // theme's overlay: the frame would show one of the pair tinted and read as
    // a style difference. The pair is photographed at rest.
    FocusManager.instance.primaryFocus?.unfocus();
    // The test pointer stays where the tap landed, which is now over the other
    // button and paints it hovered. Move it off both before the frame.
    final TestPointer pointer = TestPointer(7, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(const Offset(4, 4)));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(runFile('$name.png')).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  Future<GlobalKey> open(WidgetTester tester) async {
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
        home: Scaffold(
          backgroundColor: const Color(0xFFF2F3F8),
          body: Builder(
            builder: (BuildContext c) {
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                await maybeShowDailyHifz(c);
              });
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    ));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return key;
  }

  testWidgets('the question', (WidgetTester tester) async {
    final GlobalKey key = await open(tester);
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      // ignore: avoid_print
      if (t.data != null && t.data!.length < 60) print('Q "${t.data}"');
    }
    await shoot(tester, key, 'hifz-question');
    expect(key, isNotNull);
  });

  testWidgets('yes', (WidgetTester tester) async {
    final GlobalKey key = await open(tester);
    await tester.tap(find.text('نعم'));
    // Long enough for the tap's ink to fade: a frame that catches the ripple
    // shows one button shaded and reads as a style difference that is not
    // there.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    for (final Text t in tester.widgetList<Text>(find.byType(Text))) {
      // ignore: avoid_print
      if (t.data != null && t.data!.length < 60) print('YES "${t.data}"');
    }
    final HifzItem item = Hifz.instance.items.first;
    // ignore: avoid_print
    print('STATE ${item.state} next=${item.nextReviewAt} reviews=${item.reviews}');
    await shoot(tester, key, 'hifz-yes');
  });

  testWidgets('no', (WidgetTester tester) async {
    final GlobalKey key = await open(tester);
    await tester.tap(find.text('لا'));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final HifzItem item = Hifz.instance.items.first;
    // ignore: avoid_print
    print('STATE ${item.state} next=${item.nextReviewAt}');
    await shoot(tester, key, 'hifz-no');
  });
}
