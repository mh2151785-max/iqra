// The verse mark, reached the way the app reaches it (ReaderPage with an
// arrival position), at the real page box. One frame per case, plus the
// numbers the mark was drawn from: the rects the painter produced and the
// ink box of every medallion on the page, so "does the mark cover a number"
// is a measurement and not an opinion.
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
import 'package:iqra/ui/mushaf_pagination.dart';
import 'package:iqra/ui/quran_page.dart';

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
    PrayerService.clock = () => DateTime(2026, 12, 26, 12, 5);
    PrayerService.instance.debugSetNow(DateTime(2026, 12, 26, 12, 5));
    PrayerService.instance.compute();
  });

  // Pages that have bitten before, plus two more: the surah's first page (the
  // mark's first line is the block's first line) and a dense page.
  for (final int page in <int>[2, 99, 499, 604]) {
    testWidgets('wash on page $page', (WidgetTester tester) async {
      final GlobalKey key = GlobalKey();
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: IqraTheme.light(),
        builder: (BuildContext c, Widget? w) => Directionality(
          textDirection: TextDirection.rtl,
          child: w ?? const SizedBox.shrink(),
        ),
        home: RepaintBoundary(
          key: key,
          child: ReaderPage(page: page),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 900)));
      await tester.pump(const Duration(milliseconds: 300));
      // The reader's own pagination, once it has laid the page out: the ayah
      // it lights must be one this phone's page really holds.
      final List<Ayah> ayahs = MushafLayout.instance.ayahsOfPage(page);
      expect(ayahs, isNotEmpty);
      // The ayah the app would light: one in the middle of the page, so the
      // mark has a neighbour on both sides.
      final Ayah target = ayahs[ayahs.length ~/ 2];
      ReaderPage.jump?.call(
          page: page, surah: target.surah, ayah: target.ayah);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 700)));
      await tester.pump(const Duration(milliseconds: 300));

      // The painter's own numbers, from the painter that drew this frame.
      final List<CustomPaint> paints = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((CustomPaint p) => p.painter is AyahHighlightPainter)
          .toList();
      print('WASH page=$page target=${target.surah}:${target.ayah} '
          'painters=${paints.length}');
      for (final CustomPaint p in paints) {
        final AyahHighlightPainter hp = p.painter! as AyahHighlightPainter;
        final Size size = tester.getSize(find.byWidget(p));
        final AyahMarkLayout layout = hp.computeMarkLayout(size);
        final Offset origin = tester.getTopLeft(find.byWidget(p));
        final StringBuffer plain = StringBuffer();
        for (final InlineSpan sp in hp.spans) {
          plain.write(sp is TextSpan ? (sp.text ?? '') : '\uFFFC');
        }
        final String text = plain.toString();
        final String around = text.substring(
            hp.start.clamp(0, text.length), hp.end.clamp(0, text.length));
        print('WASH origin=$origin canvas=$size');
        print('WASH before=[${text.substring(0, hp.start)}]');
        print('WASH lit=[$around]');
        print('WASH after=[${text.substring(hp.end)}]');
        // The boxes the painter compares against, printed so the cut can be
        // checked against the ink measured from the frame.
        final TextPainter tp = TextPainter(
          text: TextSpan(children: hp.spans, style: hp.style),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
          strutStyle: mushafStrut(hp.style),
          textHeightBehavior: const TextHeightBehavior(),
        )..setPlaceholderDimensions(hp.placeholders);
        tp.layout(maxWidth: size.width);
        String box(int i) {
          final List<TextBox> bs = tp.getBoxesForSelection(
            TextSelection(baseOffset: i, extentOffset: i + 1),
            boxHeightStyle: ui.BoxHeightStyle.tight,
          );
          if (bs.isEmpty) return 'none';
          final TextBox b = bs.first;
          return 'x[${b.left.toStringAsFixed(1)}..${b.right.toStringAsFixed(1)}] '
              'y[${b.top.toStringAsFixed(1)}..${b.bottom.toStringAsFixed(1)}]';
        }
        print('WASH box(end)=${box(hp.end)} char=${text[hp.end]}');
        print('WASH box(end-1)=${box(hp.end - 1)}');
        print('WASH box(start)=${box(hp.start)}');
        print('WASH box(start-1)=${box(hp.start - 1)}');
        final String rects = layout.rects
            .map((Rect r) => '[${r.left.toStringAsFixed(1)},'
                '${r.top.toStringAsFixed(1)} '
                '${r.right.toStringAsFixed(1)},'
                '${r.bottom.toStringAsFixed(1)}]')
            .join(' ');
        print('WASH rects=$rects span=${hp.start}..${hp.end} size=$size');
      }

      await tester.runAsync(() async {
        final RenderRepaintBoundary b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final ui.Image image = await b.toImage(pixelRatio: 3);
        final ByteData? png =
            await image.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/wash-$page.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
