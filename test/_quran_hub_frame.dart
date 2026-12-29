// The Qur'an tab's card, rendered on its own so it can be put beside the
// shipped app's frame and measured.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/data/content.dart';
import 'package:iqra/ui/quran_page.dart' show QuranPage, cacheSurahNames;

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
    // A real reading position, so the card's slice shows the page it stands
    // for instead of its empty state.
    await Settings.instance.setReadingPosition(351, 24, 1);
  });

  for (final (bool dark, double scale, String name) in <(bool, double, String)>[
    (false, 1.0, 'light'),
    (true, 1.0, 'dark'),
    (false, 1.3, 'light_big'),
  ])
  testWidgets('quran hub $name', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 0);
    addTearDown(tester.view.reset);

    final GlobalKey key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MediaQuery(
        data: MediaQueryData(size: const Size(390, 844), textScaler: TextScaler.linear(scale)),
        child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: dark ? IqraTheme.dark() : IqraTheme.light(),
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const Scaffold(body: QuranPage()),
        ),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)));
    // Past the card's 520 ms entrance.
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 60));

    // The card's own box, and every line of text inside it: the proof that no
    // letter sits outside the card, which is what the owner saw on 29 Dec.
    final Finder card = find.byWidgetPredicate(
        (Widget w) => w.runtimeType.toString() == 'IqraCard');
    final Rect cardRect = tester.getRect(card.first);
    // ignore: avoid_print
    print('CARD $name x ${cardRect.left.toStringAsFixed(1)}..${cardRect.right.toStringAsFixed(1)} '
        'y ${cardRect.top.toStringAsFixed(1)}..${cardRect.bottom.toStringAsFixed(1)}');
    for (final Element e in find
        .descendant(of: card.first, matching: find.byType(Text))
        .evaluate()) {
      final Rect r = tester.getRect(find.byElementPredicate((Element x) => x == e));
      final String txt = (e.widget as Text).data ?? '';
      // ignore: avoid_print
      print('  TEXT $name "${txt.characters.take(14)}" '
          'x ${r.left.toStringAsFixed(1)}..${r.right.toStringAsFixed(1)} '
          'y ${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)} '
          '${r.left < cardRect.left - 0.01 || r.right > cardRect.right + 0.01 ? "OUTSIDE" : "inside"}');
    }
    for (final String label in <String>['المصحف', 'تابع من صفحة ١٢٩']) {
      final Finder f = find.textContaining(label.replaceAll('١٢٩', ''));
      if (f.evaluate().isEmpty) continue;
      final Rect r = tester.getRect(f.first);
      // ignore: avoid_print
      print('T "$label" rect ${r.left.toStringAsFixed(1)},${r.top.toStringAsFixed(1)} '
          'w ${r.width.toStringAsFixed(1)} h ${r.height.toStringAsFixed(1)}');
    }

    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('/downloads/b29').createSync(recursive: true);
      File('/downloads/b29/quran_hub_$name.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
