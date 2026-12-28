// The mushaf size picker, drawn at its real sizes, with the numbers printed so
// the frame can be checked against what the reader will actually set.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:iqra_theme/iqra_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:iqra/core/settings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/core/strings.dart';
import 'package:iqra/data/content.dart';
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
    if (HijriCalendar.supportedLocales.contains('ar')) {
      HijriCalendar.setLocal('ar');
    }
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Settings.instance.init();
    await Content.instance.init();
  });

  Future<void> settle(WidgetTester tester, [int ms = 600]) async {
    await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> shoot(WidgetTester tester, GlobalKey key, String path) async {
    await tester.runAsync(() async {
      final RenderRepaintBoundary b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  for (final bool dark in <bool>[false, true]) {
    testWidgets('size picker ${dark ? 'dark' : 'light'}', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 0);
      addTearDown(tester.view.reset);

      Settings.instance.mushafStep = 0;
      final GlobalKey key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: dark
              ? IqraTheme.dark(tone: IqraPageTone.byName(Settings.instance.pageTone))
              : IqraTheme.light(tone: IqraPageTone.byName(Settings.instance.pageTone)),
          builder: (BuildContext context, Widget? child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const DisplayPage(),
        ),
      ));
      await settle(tester, 800);

      // Every mushaf Text on the page, in reading order, with the size it was
      // actually laid out at and the label drawn beside it.
      final List<String> rows = <String>[];
      for (final Element e in find.byType(Text).evaluate()) {
        final Text w = e.widget as Text;
        final String data = w.data ?? '';
        if (w.style?.fontFamily != IqraFonts.mushaf) continue;
        if (data.trim().isEmpty) continue;
        final RenderParagraph rp = e.renderObject! as RenderParagraph;
        rows.add('"${data.length > 18 ? '${data.substring(0, 18)}…' : data}" '
            'size=${w.style?.fontSize} box=${rp.size.width.toStringAsFixed(1)}'
            'x${rp.size.height.toStringAsFixed(1)}');
      }
      // ignore: avoid_print
      print('MUCHAF_TEXTS ${rows.length}\n${rows.join('\n')}');

      // The numerals, which must be in the interface face, not the mushaf one.
      final List<String> labels = <String>[];
      for (final Element e in find.byType(Text).evaluate()) {
        final Text w = e.widget as Text;
        final String data = w.data ?? '';
        if (w.style?.fontFamily == IqraFonts.mushaf) continue;
        if (data.isEmpty) continue;
        if (data.length <= 8) labels.add('"$data"');
      }
      // ignore: avoid_print
      print('LABELS ${labels.join(' ')}');

      await shoot(tester, key, '/downloads/size-picker${dark ? '-dark' : ''}.png');

      // Tap the last step and prove the setting follows the tap.
      final Finder last = find.text(Tr.t('الأكبر'));
      expect(last, findsOneWidget);
      await tester.tap(last);
      await tester.pump(const Duration(milliseconds: 300));
      // ignore: avoid_print
      print('AFTER_TAP mushafStep=${Settings.instance.mushafStep}');
      expect(Settings.instance.mushafStep, IqraMushafText.steps.length - 1);
    });
  }
}
