// The full-screen reader reached the way a person reaches it: the app shell,
// the Quran tab, then the mushaf. Two frames: the page alone, then a tap that
// brings both bars up.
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
import 'package:iqra/ui/quran_page.dart' show ReaderPage, cacheSurahNames;
import 'package:iqra/ui/shell.dart';

Future<void> _loadFont(String family, List<String> assets) async {
  final FontLoader l = FontLoader(family);
  for (final String a in assets) {
    l.addFont(Future<ByteData>.value(await rootBundle.load(a)));
  }
  await l.load();
}

Future<void> _loadFontFile(String family, String path) async {
  final Uint8List bytes = File(path).readAsBytesSync();
  final FontLoader l = FontLoader(family)
    ..addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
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
    await _loadFontFile('MaterialIcons',
        '/tmp/tc/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
    await cacheSurahNames();
    Settings.instance.themeMode = ThemeMode.light;
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 30);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 30));
    PrayerService.instance.compute();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('app.iqra/notifications'),
      (MethodCall call) async => null,
    );
  });

  testWidgets('reader from the shell', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(),
      // The boundary wraps the whole navigator, not the shell: a pushed route
      // draws above the shell and outside a boundary around it, which is how
      // the first attempt photographed the hub while the reader was open.
      builder: (BuildContext c, Widget? w) => RepaintBoundary(
        key: key,
        child: MediaQuery(
          data: MediaQuery.of(c).copyWith(
            // A real phone's status bar, not zero: the question is whether the
            // page starts under the clock, and a harness that erases the inset
            // cannot answer it.
            padding: const EdgeInsets.only(top: 24),
            viewPadding: const EdgeInsets.only(top: 24),
            textScaler: TextScaler.noScaling,
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: w ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: const RootShell(),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 300));
    // The Quran tab, the way a person gets there.
    RootShell.tab.value = 2;
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));

    // The mushaf itself, from the hub's own surah index.
    final Finder fatiha = find.textContaining('ابدأ من الفاتحة');
    print('REALPATH fatihaRows=${fatiha.evaluate().length}');
    if (fatiha.evaluate().isNotEmpty) {
      await tester.tap(fatiha.first);
    } else {
      final List<String> labels = tester
          .widgetList<Text>(find.byType(Text))
          .map((Text t) => t.data ?? '')
          .where((String s) => s.isNotEmpty)
          .take(14)
          .toList();
      print('REALPATH labels=$labels');
    }
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 900)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 300));

    Future<void> shoot(String name) async {
      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 3);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    // Let the first layout settle before the first frame: the page is measured
    // against the bar it has not seen yet on the very first pass.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await tester.pump(const Duration(milliseconds: 300));
    final Finder pv = find.byType(PageView);
    print('REALPATH hidden rect=${pv.evaluate().isEmpty ? 'none' : tester.getRect(pv.first)}');
    await shoot('reader-real-hidden');
    // One tap on the page brings both bars up.
    await tester.tapAt(const Offset(180, 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 200));
    print('REALPATH shown rect=${pv.evaluate().isEmpty ? 'none' : tester.getRect(pv.first)}');
    await shoot('reader-real-shown');
    // A full page, not al-Fatiha: page 2 is al-Baqarah 1-5 and fills the box,
    // so the top edge can be seen against real text.
    // The bottom strip's own arrow, by its tooltip. (A coordinate tap here was
    // what failed before, not the button: `reader_fullscreen_test` proves the
    // arrow advances the page.)
    // The app's own jump, the one a bookmark uses, to reach a dense page.
    ReaderPage.jump?.call(page: 2, surah: null, ayah: null);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 700)));
    await tester.pump(const Duration(milliseconds: 400));
    // Bars down again, so the frame shows the page alone.
    await tester.tapAt(const Offset(180, 600));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump(const Duration(milliseconds: 200));
    await shoot('reader-real-full-hidden');
    print('REALPATH frames written');
  });
}
