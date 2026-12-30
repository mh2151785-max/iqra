// Choosing a surah in the recitation flow ends on that surah's first page,
// with its first ayah lit and the compact player in the bar. The reader used to
// stay where it was, so he had to find the surah himself while the voice ran
// three or four ayahs ahead.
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
import 'package:iqra/ui/mushaf_pagination.dart';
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
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// A timing map that puts ayah 1 at 0 s, the way a fetched map does: the
  /// player's position then names ayah 1 without any network or decoder.
  void installTimings(int surah, String name) {
    AudioService.instance.debugInstallTimings(
      rec: const Recitation(
        id: 1,
        name: 'اختبار',
        style: '',
        base: 'https://example.invalid/',
        filePattern: '{surah:03d}.mp3',
        hostCode: '',
      ),
      surahNo: surah,
      name: name,
      parsed: <AyahTiming>[
        for (int i = 1; i <= 6; i++)
          AyahTiming(i, (i - 1) * 8000, i * 8000),
      ],
    );
    AudioService.instance.debugSetPlaying(true);
  }

  Future<void> openReader(WidgetTester tester, {int page = 1}) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: ReaderPage(page: page),
    ));
    await settle(tester, 900);
  }

  testWidgets('a chosen surah opens the page that holds its first ayah',
      (WidgetTester tester) async {
    await openReader(tester, page: 1);
    expect(tester.getRect(find.byType(ReaderChrome)).width, greaterThan(0));

    // Where the flow starts: the reader is on page 1, unrelated to Ya-Sin.
    final int expected = MushafLayout.instance.pageOfAyah(36, 1);
    expect(expected, greaterThan(1),
        reason: 'the test only proves a jump if the target is not page 1');

    // What the picker does on selection: the request is set and the stack
    // above the reader comes off. Here the request is what matters - the
    // picker itself is a list of 114 rows with one callback.
    installTimings(36, 'يس');
    AudioService.instance.followRequest.value = 36;
    await settle(tester, 600);
    await tester.pumpAndSettle();

    expect(AudioService.instance.surah, 36);
    final PageController controller =
        tester.widget<PageView>(find.byType(PageView)).controller!;
    // ignore: avoid_print
    print('JUMP reader page=${(controller.page ?? 0) + 1} expected=$expected');
    expect((controller.page ?? 0).round() + 1, expected,
        reason: 'the reader must open the page that holds 36:1');
    expect(find.textContaining('متابعة التلاوة'), findsNothing,
        reason: 'following, so there is no way-back pill');
    expect(tester.state<ReaderChromeState>(find.byType(ReaderChrome)).visible,
        isTrue,
        reason: 'the bars come up with the jump, so the player is on screen');
  });

  testWidgets('the surah’s first ayah is the one lit after the jump',
      (WidgetTester tester) async {
    await openReader(tester, page: 1);
    installTimings(36, 'يس');
    // The player's first report after play(): position zero.
    AudioService.instance.debugPosition(Duration.zero);
    AudioService.instance.followRequest.value = 36;
    await settle(tester, 600);
    await tester.pumpAndSettle();

    expect(AudioService.instance.currentAyah, 1,
        reason: 'position zero is ayah 1 of the surah that was chosen');
    // The page paints a mark for the lit ayah. A mark on the page plus ayah 1
    // in the player is the first ayah lit, not a stale highlight.
    final bool painted = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .any((CustomPaint c) => c.painter.runtimeType.toString() == 'AyahHighlightPainter');
    expect(painted, isTrue, reason: 'the lit ayah is drawn on the page');
  });

  testWidgets('frame: the jumped page with the compact player', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 3);
    addTearDown(tester.view.reset);

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const ReaderPage(page: 1),
      ),
    ));
    await settle(tester, 1200);
    installTimings(36, 'يس');
    AudioService.instance.debugPosition(Duration.zero);
    AudioService.instance.followRequest.value = 36;
    await settle(tester, 800);
    await tester.pumpAndSettle();

    // ignore: avoid_print
    print('JUMP page=${MushafLayout.instance.pageOfAyah(36, 1)} '
        'shown=${tester.state<ReaderChromeState>(find.byType(ReaderChrome)).visible} '
        'ayah=${AudioService.instance.currentAyah}');
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/reader-follow-jump.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  });

  // The owner, 30 December: «لسه نفس المشكلة لما بيجي يقرأ بسم الله الرحمن
  // الرحيم ... بيجيب لي سورة الفاتحة وبعد كده بيجيب السورة التانية اللي هو
  // مراد تلاوتها». The reciter's map carries the basmala as ayah 0; the page
  // it was mapped to was al-Fatiha's, so the reader left the surah for the
  // length of the basmala and came back.
  testWidgets('the basmala window stays in the surah being recited',
      (WidgetTester tester) async {
    // The page index is built when the reader opens, so it is opened once to
    // load it before the page is asked for.
    await openReader(tester, page: 1);
    await settle(tester, 900);
    final int page = MushafLayout.instance.pageOfAyah(6, 1);
    expect(page, greaterThan(1),
        reason: 'the test only proves a jump if al-Anam is not page 1');
    expect(MushafLayout.instance.pageOfAyah(6, 0), page,
        reason: 'ayah 0 is the basmala of surah 6, so it is on surah 6 page 1');

    await openReader(tester, page: page);
    AudioService.instance.debugInstallTimings(
      rec: const Recitation(
        id: 2,
        name: 'مشاري راشد العفاسي',
        style: '',
        base: 'https://example.invalid/',
        filePattern: '{surah:03d}.mp3',
        hostCode: '',
      ),
      surahNo: 6,
      name: 'الأنعام',
      parsed: <AyahTiming>[
        const AyahTiming(0, 0, 4000),
        for (int i = 1; i <= 6; i++) AyahTiming(i, i * 4000, (i + 1) * 4000),
      ],
    );
    AudioService.instance.debugSetPlaying(true);
    // The position, not seekToAyah: seek waits on the player, and a test has
    // no player to answer. Position zero falls inside ayah 0's own window -
    // the basmala - which is exactly the state the real flow reaches.
    AudioService.instance.debugPosition(Duration.zero);
    // Fixed pumps, not pumpAndSettle: the compact player's own ticker never
    // comes to rest, so pumpAndSettle waits for a frame that never arrives
    // (the builder timed out on this test). Three pumps carry the page move
    // and the highlight through.
    await settle(tester, 600);
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }

    final PageController controller =
        tester.widget<PageView>(find.byType(PageView)).controller!;
    // ignore: avoid_print
    print('BASMALA reader page=${(controller.page ?? 0).round() + 1} '
        'expected=$page ayah=${AudioService.instance.currentAyah}');
    expect((controller.page ?? 0).round() + 1, page,
        reason: 'the basmala of al-Anam must not open al-Fatiha');
  });
}
