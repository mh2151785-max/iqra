// Frames for the reader after the owner's four asks: the turn arrows out, the
// recitation banner across the full width, one tap for the bars, and no dark
// bands at the sides. The page box is printed for both bar states so the
// "nothing moved" claim is a measurement, not an impression.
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
import 'package:iqra/data/audio.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/player_page.dart';
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/reader_chrome.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader loader = FontLoader(family);
  for (final String a in assets) {
    loader.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await loader.load();
}

Future<void> _loadFontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader loader = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUpAll(() async {
    await _loadFont('UthmanicHafs',
        <String>['packages/iqra_theme/fonts/UthmanicHafs1Ver18.ttf']);
    await _loadFont('IBMPlexSansArabic', <String>[
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Regular.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Medium.ttf',
      'packages/iqra_theme/fonts/IBMPlexSansArabic-Bold.ttf',
    ]);
    await _loadFontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
  });

  Future<void> settle(WidgetTester tester, [int ms = 400]) async {
    await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> run(WidgetTester tester, {bool dark = false}) async {
    const Recitation rec = Recitation(
      id: 1,
      name: 'أبو بكر الشاطري',
      style: 'مرتل',
      base: 'shatri',
    );
    AudioService.instance.debugInstallTimings(
      rec: rec,
      surahNo: 29,
      name: 'العنكبوت',
      parsed: const <AyahTiming>[
        AyahTiming(1, 0, 12000),
        AyahTiming(2, 12000, 24000),
      ],
    );
    AudioService.instance.debugSetPlaying(true);
    AudioService.instance.debugPosition(const Duration(seconds: 7));

    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 0);
    addTearDown(tester.view.reset);

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? IqraTheme.dark() : IqraTheme.light(),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ReaderPage(page: 589),
      ),
    ));
    await settle(tester, 1400);

    Future<void> shoot(String path) async {
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 3);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File(path).writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    final int arrows = find.byTooltip('الصفحة السابقة').evaluate().length +
        find.byTooltip('الصفحة التالية').evaluate().length;

    await shoot('/downloads/reader-four-hidden${dark ? '-dark' : ''}.png');
    final Rect chromeHidden = tester.getRect(find.byType(ReaderChrome));

    // One tap, in the middle of the page, nothing else.
    await tester.tapAt(tester.getCenter(find.byType(ReaderChrome)));
    await tester.pumpAndSettle();
    final bool shown =
        tester.state<ReaderChromeState>(find.byType(ReaderChrome)).visible;
    await shoot('/downloads/reader-four-shown${dark ? '-dark' : ''}.png');
    final Rect chromeShown = tester.getRect(find.byType(ReaderChrome));
    final Rect banner = tester.getRect(find.byType(MiniPlayer));
    final Rect pager = tester.getRect(find.byType(PageView));
    // ignore: avoid_print
    print('PAGER=${pager.top}..${pager.bottom} PILL=${banner.top}..${banner.bottom} '
        'CLEAR=${banner.top - pager.bottom}');
    final double screen = tester.view.physicalSize.width /
        tester.view.devicePixelRatio;

    // ignore: avoid_print
    print('ARROWS=$arrows SHOWN_AFTER_ONE_TAP=$shown '
        'SCREEN=$screen BANNER=${banner.left}..${banner.right} '
        '(w=${banner.width}) CHROME_HIDDEN=$chromeHidden CHROME_SHOWN=$chromeShown');

    expect(arrows, 0, reason: 'the turn arrows must be gone');
    expect(shown, isTrue, reason: 'one tap must raise the bars');
    expect(pager.bottom, lessThanOrEqualTo(banner.top + 0.01),
        reason: 'no page ink may sit under the pill: the page box ends where '
            'the pill begins');
    expect(banner.width, greaterThan(screen - 20),
        reason: 'the banner takes the width the arrows used to hold');
    expect(chromeHidden, chromeShown,
        reason: 'the page box must not move when the bars come up');
  }

  testWidgets('reader: arrows out, banner full width, one tap',
      (WidgetTester tester) => run(tester));

  testWidgets('the densest page draws at the full step in the reader',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 0);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const ReaderPage(page: 604),
    ));
    await settle(tester, 1400);
    double? best;
    double tallest = 0;
    for (final Element e in find.byType(RichText).evaluate()) {
      final RenderParagraph r = e.renderObject! as RenderParagraph;
      final double? size = r.text.style?.fontSize;
      if (size == null || r.text.style?.fontFamily != IqraFonts.mushaf) continue;
      if (r.size.height > tallest) {
        tallest = r.size.height;
        best = size;
      }
    }
    // ignore: avoid_print
    print('PAGE604 painted=$best tallestBlock=${tallest.toStringAsFixed(1)}');
  });

  testWidgets('reader: the same in the dark theme',
      (WidgetTester tester) => run(tester, dark: true));
}
