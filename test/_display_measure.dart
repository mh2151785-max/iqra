// The display page, measured: the rect of every size row and colour card, the
// paddings and the type sizes, printed in dp so they can be compared with the
// shipped app's own frame instead of by eye.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/ui/more_page.dart' show DisplayPage;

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
  });

  for (final (bool dark, String name) in <(bool, String)>[
    (false, 'light'),
    (true, 'dark'),
  ])
  testWidgets('display page full, $name', (WidgetTester tester) async {
    // A tall view: the whole page in one frame, top to bottom, no scrolling
    // and nothing cut off.
    tester.view.physicalSize = const Size(390 * 2, 1400 * 2);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(top: 24 * 2, bottom: 0);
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
        home: const DisplayPage(),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)));
    await tester.pump(const Duration(milliseconds: 60));

    // Every card on the page, in order, with its own rect.
    final Finder cards = find.byType(InkWell);
    for (int i = 0; i < cards.evaluate().length; i++) {
      final Rect r = tester.getRect(cards.at(i));
      // ignore: avoid_print
      print('CARD#$i x ${r.left.toStringAsFixed(1)}..${r.right.toStringAsFixed(1)} '
          'w ${r.width.toStringAsFixed(1)} y ${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)} '
          'h ${r.height.toStringAsFixed(1)}');
    }
    final Finder checks = find.byIcon(Icons.check);
    for (int i = 0; i < checks.evaluate().length; i++) {
      final Rect r = tester.getRect(checks.at(i));
      // ignore: avoid_print
      print('CHECK#$i x ${r.left.toStringAsFixed(1)}..${r.right.toStringAsFixed(1)} '
          'y ${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)}');
    }
    for (final String label in <String>[
      'حجم خط المصحف',
      'لون صفحة المصحف',
      'المظهر',
      'صغير',
      'متوسط',
      'كبير',
      'أكبر',
      'الأكبر',
      'ليل',
      'رملي',
      'ورق',
    ]) {
      final Finder f = find.text(label);
      if (f.evaluate().isEmpty) continue;
      final Rect r = tester.getRect(f.first);
      final Text w = tester.widget<Text>(f.first);
      // ignore: avoid_print
      print('TEXT "$label" size ${w.style?.fontSize} weight ${w.style?.fontWeight} '
          'color ${w.style?.color} rect ${r.left.toStringAsFixed(1)},'
          '${r.top.toStringAsFixed(1)} h ${r.height.toStringAsFixed(1)}');
    }

    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 2);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('/downloads/b29').createSync(recursive: true);
      File('/downloads/b29/display_$name.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
